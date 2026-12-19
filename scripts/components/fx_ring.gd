extends Node2D
class_name EmberfallFxRing

## Expanding ring that fades out: meteor impacts, Égida breaking, shard
## bounces. `flatten` < 1 squashes it into a ground ellipse (3/4 view).

var color := Color.WHITE
var radius := 60.0
var lifetime := 0.35
var width := 5.0
var flatten := 0.6
## Filled rings tint the ground through EmberfallAreaLayer, so several blasts
## at once don't add up.
var fill := false
## Drawn on the ground, under the enemies.
var ground := false
var _age := 0.0

func _init() -> void:
	material = EmberfallFx.additive()
	z_index = 5

func _ready() -> void:
	EmberfallShape.set_reach(self, radius * 1.15 + width * 2.0)
	if ground:
		z_index = -1
	if fill:
		add_to_group(EmberfallAreaLayer.GROUP)

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	queue_redraw()

func _current_radius() -> float:
	return radius * (0.25 + 0.75 * (1.0 - pow(1.0 - _age / lifetime, 3.0)))

func paint_area(canvas: CanvasItem) -> void:
	var r := _current_radius()
	EmberfallShape.oval(canvas, Vector2.ZERO, Vector2(r, r * flatten), Color(color, 1.0 - _age / lifetime))

func _draw() -> void:
	var t := _age / lifetime
	var r := _current_radius()
	var alpha := 1.0 - t
	if not fill and not ground:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, flatten))
		EmberfallFx.glow(self, Vector2.ZERO, r * 0.7, color, 0.22 * alpha)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	EmberfallShape.arc(self, Vector2.ZERO, r, 0.0, TAU, Color(color, 0.25 * alpha), width * 2.6 * (1.0 - t * 0.6), flatten)
	EmberfallShape.arc(self, Vector2.ZERO, r, 0.0, TAU, Color(color, 0.8 * alpha), width * (1.0 - t * 0.6), flatten)
	EmberfallShape.arc(self, Vector2.ZERO, r, 0.0, TAU, Color(1, 1, 1, 0.6 * alpha), maxf(1.0, width * 0.3), flatten)
