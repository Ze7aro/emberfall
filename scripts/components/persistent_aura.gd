extends Node2D
class_name EmberfallPersistentAura

## Visual-only companion for Aura Ígnea: a child of the player that just
## follows them. Damage and intervals stay owned by game_world. Drawn in
## code (§8): a faint warm disc with a flickering edge and embers rising
## from inside it, instead of the opaque fuego_constante sprite.

var radius := 44.0
var evolved := false
var _time := 0.0
var _color := Color("ff8a3d")
var _embers: Array[Vector3] = [] # x, y (unit disc), phase
## Flame sprites (aura/llama/) ride the edge on a normal-blend layer.
var _sprite_layer: Node2D
const FLAME_SIZE := Vector2(20.0, 30.0)
const EDGE_LOOP := TAU / 3.0 # seconds until the two waves of the edge repeat
const EDGE_FRAMES := 40
static var _edge_meshes := {} # Vector2(frame, width / radius) -> ArrayMesh

func _init() -> void:
	material = EmberfallFx.additive()
	for i in 16:
		var p := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 0.9
		_embers.append(Vector3(p.x, p.y, randf()))

func _ready() -> void:
	add_to_group(EmberfallAreaLayer.GROUP)
	if EmberfallVfxArt.has("aura/llama"):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_flames)

## Re-run on every pick so Área / level / Corona Solar resize the visual.
func setup(aura_radius: float, is_evolved: bool) -> void:
	radius = aura_radius
	evolved = is_evolved
	_color = AbilityCatalog.color("fire")
	if evolved:
		_color = EmberfallFx.evolved_color(_color)

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_time += delta
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _flame_count() -> int:
	return clampi(int(radius / 6.0), 10, 24)

## Each flame stands on the edge with its own phase so they never flicker in sync.
func _draw_flames(canvas: CanvasItem) -> void:
	var flicker := 0.85 + 0.15 * sin(_time * 9.0) * sin(_time * 5.3)
	var tint := Color(1.0, 0.92, 0.7, 0.9 * flicker) if evolved else Color(1, 1, 1, 0.85 * flicker)
	var count := _flame_count()
	for i in count:
		var a := TAU * float(i) / float(count) + _time * 0.35
		var base := Vector2.from_angle(a) * radius
		base = Vector2(round(base.x), round(base.y))
		EmberfallVfxArt.draw_frames(canvas, "aura/llama", _time + float(i) * 0.37, 8.0, base - Vector2(0.0, FLAME_SIZE.y * 0.42), FLAME_SIZE, tint)

## The wavering edge at this moment for an aura of radius 1. It loops, so its
## frames are built once instead of rebuilding the outline every frame.
func _edge_mesh(width: float) -> ArrayMesh:
	var frame := int(_time * EDGE_FRAMES / EDGE_LOOP) % EDGE_FRAMES
	var share := exp(snappedf(log(width), 0.1))
	var key := Vector2(frame, share)
	if not _edge_meshes.has(key):
		var time := EDGE_LOOP * float(frame) / float(EDGE_FRAMES)
		var edge := PackedVector2Array()
		for i in 48:
			var a := TAU * float(i) / 48.0
			edge.append(Vector2.from_angle(a) * (1.0 + 0.05 * sin(a * 7.0 + time * 6.0) + 0.035 * sin(a * 13.0 - time * 9.0)))
		_edge_meshes[key] = EmberfallShape.band_mesh(edge, share, true)
	return _edge_meshes[key]

## Ground tint, blended once with every other area (EmberfallAreaLayer).
func paint_area(canvas: CanvasItem) -> void:
	EmberfallShape.disc(canvas, Vector2.ZERO, radius, _color)

func _draw() -> void:
	var flicker := 0.85 + 0.15 * sin(_time * 9.0) * sin(_time * 5.3)
	# The edge wavers like fire instead of being a clean circle.
	draw_mesh(_edge_mesh(3.5 / radius), null, Transform2D(0.0, Vector2(radius, radius), 0.0, Vector2.ZERO), Color(_color, 0.55 * flicker))
	var core := radius * 0.94
	draw_mesh(_edge_mesh(1.5 / core), null, Transform2D(0.0, Vector2(core, core), 0.0, Vector2.ZERO), Color(1.0, 0.9, 0.6, 0.35 * flicker))
	# Flame tongues licking up from the edge (fallback when there is no sprite).
	for i in (0 if _sprite_layer else 14):
		var a := TAU * float(i) / 14.0 + _time * 0.35
		var base := Vector2.from_angle(a) * radius
		var height := 9.0 + 7.0 * (0.5 + 0.5 * sin(_time * 7.0 + i * 1.7))
		var half := 3.5
		draw_colored_polygon(PackedVector2Array([base + Vector2(-half, 0), base + Vector2(sin(_time * 5.0 + i) * 2.0, -height), base + Vector2(half, 0)]), Color(_color.lerp(Color(1.0, 0.9, 0.55), 0.35), 0.5 * flicker))
	if evolved:
		# Corona Solar: short sun rays turning slowly around the edge.
		for i in 12:
			var dir := Vector2.from_angle(_time * 0.5 + TAU * float(i) / 12.0)
			var reach := 1.1 + 0.05 * sin(_time * 4.0 + i)
			draw_line(dir * radius * 0.94, dir * radius * (reach + 0.06), Color(EmberfallFx.GOLD, 0.6 * flicker), 3.0)
	# Embers: rise a little, drift and fade, then start again lower down.
	for ember in _embers:
		var t := fposmod(_time * 0.8 + ember.z, 1.0)
		var at := Vector2(ember.x + sin(_time * 3.0 + ember.z * TAU) * 0.05, ember.y) * radius
		at.y -= t * 30.0
		var k := sin(PI * t)
		var hot := _color.lerp(Color(1.0, 0.92, 0.6), 1.0 - t)
		at = Vector2(round(at.x / 2.0) * 2.0, round(at.y / 2.0) * 2.0)
		var ember_size := 4.0 if t < 0.55 else 2.0
		draw_rect(Rect2(at - Vector2.ONE * ember_size * 0.5, Vector2.ONE * ember_size), Color(hot, 0.85 * k))
