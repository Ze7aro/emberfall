class_name EmberfallFx
extends RefCounted

## Shared look for ability visuals (PLAN_FINALIZACION §8.2): white core,
## the ability's color, and an additive halo. Static helpers only; the
## nodes that use them draw in their own _draw().

const GOLD := Color("ffd27a")

static var _additive: CanvasItemMaterial

## Additive blending: overlapping effects add up and glow on the dark floor.
static func additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive

## Halo strength, lowered by "Reducir temblor y destellos".
static func glow_strength() -> float:
	return 0.45 if GameState.reduce_motion else 1.0

## Soft round halo that fades smoothly to nothing. `radius` is where the
## light is still clearly visible; the falloff reaches a bit further.
static func glow(canvas: CanvasItem, at: Vector2, radius: float, color: Color, alpha: float = 0.35) -> void:
	var a := minf(1.0, alpha * 1.7) * glow_strength()
	EmberfallShape.soft(canvas, at, radius * 1.6, Color(color, a))

## Short streaks flying out from a point (impacts, bursts). `t` is 0..1.
static func burst(canvas: CanvasItem, at: Vector2, radius: float, color: Color, t: float, count: int = 6, spin: float = 0.0) -> void:
	var fade := 1.0 - t
	for i in count:
		var dir := Vector2.from_angle(spin + TAU * float(i) / float(count))
		EmberfallShape.ray(canvas, at + dir * radius * (0.35 + 0.65 * t), at + dir * radius * (0.75 + 0.65 * t), Color(color, fade), 2.5 * fade + 0.5)

## Evolutions shift toward gold/white so they read as "more".
static func evolved_color(color: Color) -> Color:
	return color.lerp(GOLD, 0.45).lightened(0.15)

## Fading trail through `points` (oldest first, local space): each segment
## gets wider and more opaque toward the head.
static func trail(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	var count := points.size()
	if count < 2:
		return
	for i in count - 1:
		var k := float(i + 1) / float(count - 1)
		canvas.draw_line(points[i], points[i + 1], Color(color, 0.55 * k * k), maxf(1.0, width * k))
