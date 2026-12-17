extends Node2D
class_name EmberfallSnowfall

## Falling snow over the glacier chapters (ChapterCatalog.weather "snow").
## Purely visual: no gameplay effect. Two layers of small square flakes
## (pixel-art friendly): a far one that drifts slowly and only partly follows
## the camera, and a near one that sits in the world. Flakes live in screen
## space modulo the visible rect, so they always cover the view without
## spawning or freeing anything. Paused with the run. game_world puts it on
## its own CanvasLayer (above the world, under the HUD) so the ambient light
## doesn't darken it.

const FAR_COUNT := 80
const NEAR_COUNT := 45
const WIND := 14.0 # px/s to the right

## [x, y] in 0..1 of the view, size, fall speed, sway phase, parallax.
var _flakes: Array[PackedFloat32Array] = []
var _time := 0.0

func _ready() -> void:
	var calm := GameState.reduce_motion
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	for layer in 2:
		var near := layer == 1
		var count := NEAR_COUNT if near else FAR_COUNT
		if calm:
			count /= 2
		for i in count:
			_flakes.append(PackedFloat32Array([
				rng.randf(), rng.randf(),
				rng.randf_range(3.0, 4.0) if near else rng.randf_range(2.0, 3.0),
				(rng.randf_range(42.0, 64.0) if near else rng.randf_range(18.0, 30.0)) * (0.5 if calm else 1.0),
				rng.randf() * TAU,
				1.0 if near else 0.6,
			]))

func _process(delta: float) -> void:
	if GameState.screen == "playing":
		_time += delta
	queue_redraw()

func _draw() -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if view.size.x <= 0.0 or view.size.y <= 0.0:
		return
	var center := view.get_center()
	for f in _flakes:
		var parallax := f[5]
		var sway := sin(_time * 1.3 + f[4]) * 10.0
		var x := f[0] * view.size.x + WIND * _time * parallax + sway - center.x * parallax
		var y := f[1] * view.size.y + f[3] * _time - center.y * parallax
		var at := view.position + Vector2(fposmod(x, view.size.x), fposmod(y, view.size.y))
		var size := f[2]
		var alpha := 0.8 if parallax >= 1.0 else 0.45
		draw_rect(Rect2(at.round(), Vector2(size, size)), Color(0.92, 0.97, 1.0, alpha))
