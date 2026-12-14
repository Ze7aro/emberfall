class_name EmberfallVfxArt
extends RefCounted

## Sprite art for ability bodies, impacts and status badges
## (assets/habilidades/efectos/<folder>/frame_NN.png). Motion, glow, trails
## and areas stay drawn in code. Missing files just return empty, so callers
## keep their drawn fallback.

const DIR := "res://assets/habilidades/efectos/"
static var _cache := {}

## frame_00.png, frame_01.png… of one folder, in order.
static func frames(folder: String) -> Array:
	if _cache.has(folder):
		return _cache[folder]
	var found: Array = []
	var i := 0
	while ResourceLoader.exists("%s%s/frame_%02d.png" % [DIR, folder, i]):
		found.append(load("%s%s/frame_%02d.png" % [DIR, folder, i]))
		i += 1
	_cache[folder] = found
	return found

## Draws one looping frame sequence, centered and sized by the caller. Returns
## false when the folder has no frames so each effect can keep its code fallback.
static func draw_frames(canvas: CanvasItem, folder: String, time: float, fps: float, center: Vector2, size: Vector2, tint: Color = Color.WHITE, ping_pong: bool = false) -> bool:
	var animation := frames(folder)
	if animation.is_empty():
		return false
	var frame_count := animation.size()
	var frame_index := int(floor(maxf(0.0, time) * maxf(0.0, fps)))
	if ping_pong and frame_count > 2:
		var cycle_length := frame_count * 2 - 2
		frame_index %= cycle_length
		if frame_index >= frame_count:
			frame_index = cycle_length - frame_index
	else:
		frame_index %= frame_count
	var texture: Texture2D = animation[frame_index]
	canvas.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, tint)
	return true

## One-shot sequences (impacts, breaks): `progress` 0..1 walks from the first
## to the last frame once. Returns false when the folder has no frames.
static func draw_progress(canvas: CanvasItem, folder: String, progress: float, center: Vector2, size: Vector2, tint: Color = Color.WHITE) -> bool:
	var animation := frames(folder)
	if animation.is_empty():
		return false
	var frame_index := clampi(int(progress * animation.size()), 0, animation.size() - 1)
	var texture: Texture2D = animation[frame_index]
	canvas.draw_texture_rect(texture, Rect2(center - size * 0.5, size), false, tint)
	return true

static func has(folder: String) -> bool:
	return not frames(folder).is_empty()

const SPRITE_LAYER := preload("res://scripts/components/sprite_layer.gd")

## Adds a normal-blend child to `parent` that calls `painter(canvas)` on each
## redraw. Call queue_redraw() on the returned node together with the parent.
static func sprite_layer(parent: Node, painter: Callable) -> Node2D:
	var layer: Node2D = SPRITE_LAYER.new()
	layer.painter = painter
	parent.add_child(layer)
	return layer

## Impact sprites dim under "Reducir temblor y destellos".
static func flash_alpha() -> float:
	return 0.6 if GameState.reduce_motion else 1.0

## A single named image (e.g. estados/burn.png), or null.
static func image(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(DIR + path) if ResourceLoader.exists(DIR + path) else null
	return _cache[path]
