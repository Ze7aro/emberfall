extends Node2D
class_name EmberfallSlashFx

## Tajo Sombrío's visual: two filled crescents sweeping out to both sides of
## the player, thick in the middle and tapering at the tips, with a white
## cutting edge. Visual only — game_world applies the damage over the same
## rectangle (`half_width` × `half_height`).

const LIFETIME := 0.30
const SEGMENTS := 14

var half_width := 70.0
var half_height := 23.0
var color := Color("b07cff")
var evolved := false
var _age := 0.0
## Crescent sprite (slash/), drawn on a normal-blend layer. The art bulges to
## the left, so the right-hand cut is mirrored.
var _sprite_layer: Node2D

func _ready() -> void:
	z_index = 2
	material = EmberfallFx.additive()
	if evolved:
		color = EmberfallFx.evolved_color(color)
	if EmberfallVfxArt.has("slash"):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_crescents)

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _reach(t: float) -> float:
	return 1.0 - pow(1.0 - minf(1.0, t * 2.2), 3.0)

func _draw_crescents(canvas: CanvasItem) -> void:
	var t := _age / LIFETIME
	var size := half_height * (3.3 if evolved else 2.9)
	var outer := half_width * (0.55 + 0.45 * _reach(t))
	var tint := Color(1.0, 0.9, 0.7) if evolved else Color.WHITE
	for side: float in [-1.0, 1.0]:
		var center := Vector2(side * (outer - size * 0.28), 0.0)
		canvas.draw_set_transform(center, 0.0, Vector2(-side, 1.0))
		EmberfallVfxArt.draw_progress(canvas, "slash", t, Vector2.ZERO, Vector2.ONE * size, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var t := _age / LIFETIME
	# Fast sweep out, then hold and fade.
	var reach := _reach(t)
	var alpha := 1.0 - maxf(0.0, t - 0.35) / 0.65
	var thickness := (26.0 if evolved else 19.0) * (1.0 - t * 0.5)
	for side: float in [-1.0, 1.0]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in SEGMENTS + 1:
			var k := float(i) / float(SEGMENTS)
			var y := lerpf(-half_height, half_height, k) * 1.3
			var bulge := sin(k * PI)
			var x := side * half_width * (0.3 + 0.7 * bulge) * (0.55 + 0.45 * reach)
			outer.append(Vector2(x, y))
			# Tips are shared with the outer edge; repeating them would leave
			# duplicate points and break the polygon fill.
			if i > 0 and i < SEGMENTS:
				inner.append(Vector2(x - side * thickness * bulge, y))
		if not _sprite_layer:
			var shape := outer.duplicate()
			inner.reverse()
			shape.append_array(inner)
			draw_colored_polygon(shape, Color(color, 0.7 * alpha))
			draw_polyline(outer, Color(color.lightened(0.4), 0.8 * alpha), 6.0)
			draw_polyline(outer, Color(1, 1, 1, 0.95 * alpha), 2.5)
		# Three square cutting sparks travel with each side of the sweep.
		for spark in 3:
			var k := fposmod(t * 1.5 + float(spark) / 3.0, 1.0)
			var x := side * half_width * (0.3 + 0.7 * sin(k * PI)) * (0.55 + 0.45 * reach)
			var y := lerpf(-half_height, half_height, k) * 1.3
			var size := 3.0 if spark == 1 else 2.0
			draw_rect(Rect2(Vector2(x, y) - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(1, 1, 1, alpha * (1.0 - k * 0.45)))
		for index: int in [SEGMENTS >> 2, SEGMENTS >> 1, SEGMENTS - (SEGMENTS >> 2)]:
			EmberfallFx.glow(self, outer[index], 26.0, color, 0.45 * alpha)
