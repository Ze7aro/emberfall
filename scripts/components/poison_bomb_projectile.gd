extends Node2D
class_name EmberfallPoisonBombProjectile

## Visual-only lob for Bomba Venenosa. The root moves linearly from origin to
## target (so the eventual puddle position is exact, never touched by the
## arc), the flask is drawn higher up along a short visual arc, and a flat
## shadow tracks the ground position beneath it. On arrival this frees itself
## and emits `landed`, which game_world uses to hand off to the existing
## EmberfallPoisonPool for the splash + persistent puddle + damage ticks.

signal landed(pos: Vector2)

const TRAVEL_TIME := 0.35
const ARC_HEIGHT := 46.0

var origin := Vector2.ZERO
var destination := Vector2.ZERO
var _elapsed := 0.0
var _color := Color("8ee05a")

func _ready() -> void:
	z_index = 2
	_color = AbilityCatalog.color("poison_bomb")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func launch(from: Vector2, to: Vector2) -> void:
	origin = from
	destination = to
	global_position = from

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_elapsed += delta
	var progress := clampf(_elapsed / TRAVEL_TIME, 0.0, 1.0)
	global_position = origin.lerp(destination, progress)
	queue_redraw()
	if progress >= 1.0:
		landed.emit(global_position)
		queue_free()

func _draw() -> void:
	var progress := clampf(_elapsed / TRAVEL_TIME, 0.0, 1.0)
	var lift := sin(PI * progress)
	# Shadow on the ground track, smaller while the flask is at its peak.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	EmberfallShape.disc(self, Vector2.ZERO, 11.0 * (1.0 - 0.3 * lift), Color(0, 0, 0, 0.3))
	# Sprite flask (poison/frasco/): its frames already tumble, so no rotation here.
	if EmberfallVfxArt.has("poison/frasco"):
		draw_set_transform(Vector2(0, -ARC_HEIGHT * lift), 0.0, Vector2.ONE)
		EmberfallFx.glow(self, Vector2.ZERO, 18.0, _color, 0.3)
		EmberfallVfxArt.draw_frames(self, "poison/frasco", _elapsed, 14.0, Vector2.ZERO, Vector2(26.0, 26.0))
		return
	draw_set_transform(Vector2(0, -ARC_HEIGHT * lift), progress * TAU * 1.5, Vector2.ONE * 1.7)
	# Pixel flask: a stepped glass silhouette with a visible band of poison.
	EmberfallFx.glow(self, Vector2.ZERO, 11.0, _color, 0.35)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-2, -6), Vector2(2, -6), Vector2(2, -3), Vector2(5, -1),
		Vector2(5, 4), Vector2(3, 6), Vector2(-3, 6), Vector2(-5, 4),
		Vector2(-5, -1), Vector2(-2, -3)
	]), Color(0.82, 0.95, 0.86, 0.9))
	draw_rect(Rect2(-4, 1, 8, 4), Color(_color, 0.95))
	draw_rect(Rect2(-2, -8, 4, 3), Color("d9f5e8"))
	draw_rect(Rect2(-3, -1, 2, 2), Color.WHITE)
	draw_rect(Rect2(2, 2, 2, 2), Color(0.8, 1.0, 0.7, 0.9))
