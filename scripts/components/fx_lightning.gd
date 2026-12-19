extends Node2D
class_name EmberfallLightning

## Lightning bolt between two world points (Cadena Eléctrica's rain, weapon
## chains): a jagged line that
## re-rolls its shape a few times while it fades, with a white core, the
## ability's color and a wide soft glow. Lives in world space (position 0).

const LIFETIME := 0.30
const RESHAPE_EVERY := 0.06

var from := Vector2.ZERO
var to := Vector2.ZERO
var color := Color("6ad8ff")
var thick := 1.0
var _age := 0.0
var _reshape := 0.0
var _points := PackedVector2Array()
## Impact spark sprite (chain/impacto/) at the target, on a normal-blend layer.
var _sprite_layer: Node2D

func _init() -> void:
	material = EmberfallFx.additive()
	z_index = 5

func _ready() -> void:
	_build()
	if EmberfallVfxArt.has("chain/impacto"):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_impact)

func _draw_impact(canvas: CanvasItem) -> void:
	var tint := Color(1, 1, 1, EmberfallVfxArt.flash_alpha())
	EmberfallVfxArt.draw_progress(canvas, "chain/impacto", _age / LIFETIME, to, Vector2.ONE * 40.0 * thick, tint)

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	_reshape += delta
	if _reshape >= RESHAPE_EVERY:
		_reshape = 0.0
		_build()
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _build() -> void:
	_points = PackedVector2Array()
	var diff := to - from
	var normal := diff.orthogonal().normalized()
	var steps := clampi(int(diff.length() / 18.0), 3, 14)
	var jitter := clampf(diff.length() * 0.08, 6.0, 16.0)
	_points.append(from)
	for i in range(1, steps):
		var k := float(i) / float(steps)
		var point := from + diff * k + normal * randf_range(-jitter, jitter)
		# Snap only the inner vertices; the bolt still touches both targets.
		_points.append(Vector2(round(point.x / 4.0) * 4.0, round(point.y / 4.0) * 4.0))
	_points.append(to)

func _draw() -> void:
	var alpha := 1.0 - _age / LIFETIME
	var g := EmberfallFx.glow_strength()
	EmberfallShape.strip(self, _points, Color(color, 0.22 * alpha * g), 18.0 * thick)
	EmberfallShape.strip(self, _points, Color(color, 0.9 * alpha), 6.0 * thick)
	EmberfallShape.strip(self, _points, Color(1, 1, 1, alpha), 2.4 * thick)
	# A short fork off the middle of the bolt.
	if _points.size() >= 4:
		var mid := _points[_points.size() >> 1]
		var along := (to - from).normalized()
		var fork := mid + along.rotated(0.9 if (_points.size() & 1) == 0 else -0.9) * 22.0 * thick
		fork = Vector2(round(fork.x / 4.0) * 4.0, round(fork.y / 4.0) * 4.0)
		draw_line(mid, fork, Color(color, 0.8 * alpha), 3.0 * thick)
		draw_line(mid, fork, Color(1, 1, 1, 0.8 * alpha), 1.2 * thick)
	# Square impact sparks read cleanly at the game's pixel scale.
	var spark_size := 0.0 if _sprite_layer else 4.0 * thick
	draw_rect(Rect2(to - Vector2(spark_size * 0.5, spark_size * 0.5), Vector2.ONE * spark_size), Color(1, 1, 1, alpha))
	EmberfallFx.glow(self, from, 12.0 * thick, color, 0.4 * alpha)
	EmberfallFx.glow(self, to, 20.0 * thick, color, 0.6 * alpha)
	EmberfallFx.burst(self, to, 16.0 * thick, Color(1, 1, 1), _age / LIFETIME, 5, _points.size() * 0.7)
