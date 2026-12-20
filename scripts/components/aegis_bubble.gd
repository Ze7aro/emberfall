extends Node2D
class_name EmberfallAegisBubble

## Égida Rúnica: a shimmering hexagon around the player while a charge is
## stored (a second, outer one for Bastión's second charge). game_world
## owns the charges (a mage's own shield shows here too); breaking it spawns a ring and sparks there.

const RADIUS := 46.0

var game_ref: Node
var evolved := false
var _time := 0.0
var _shown := 0.0 # eases in when a charge comes back
var _last_charges := 0
var _break_flash := 0.0
## Bubble and break sprites (aegis/, aegis/ruptura/) on a normal-blend layer;
## the additive glow and the running highlight stay in code.
var _sprite_layer: Node2D
const BREAK_TIME := 0.4
var _break_age := -1.0

func _init() -> void:
	material = EmberfallFx.additive()
	position = Vector2(0, -6)

func _ready() -> void:
	if EmberfallVfxArt.has("aegis"):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_sprites)

func _process(delta: float) -> void:
	_time += delta
	var charges: int = game_ref.shield_charges() if is_instance_valid(game_ref) else 0
	if charges < _last_charges:
		_break_flash = 1.0
		_break_age = 0.0
	_last_charges = charges
	_break_flash = move_toward(_break_flash, 0.0, delta * 4.0)
	if _break_age >= 0.0:
		_break_age += delta
		if _break_age >= BREAK_TIME:
			_break_age = -1.0
	_shown = move_toward(_shown, 1.0 if charges > 0 else 0.0, delta * 4.0)
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _layer_radius(layer: int) -> float:
	return (RADIUS + layer * 7.0) * (0.85 + 0.15 * _shown)

## The art is a circle filling ~97% of its frame; it is squashed to 0.9 tall
## like the code hexagon so it sits in the same 3/4 view.
func _draw_sprites(canvas: CanvasItem) -> void:
	if not is_instance_valid(game_ref):
		return
	var tint := Color(1.0, 0.92, 0.7) if evolved else Color.WHITE
	if _shown > 0.0:
		for layer in maxi(game_ref.shield_charges(), 1):
			var d := _layer_radius(layer) * 2.06
			EmberfallVfxArt.draw_frames(canvas, "aegis", _time + layer * 0.3, 5.0, Vector2.ZERO, Vector2(d, d * 0.9), Color(tint, 0.85 * _shown), true)
	if _break_age >= 0.0:
		var d := _layer_radius(0) * 2.3
		EmberfallVfxArt.draw_progress(canvas, "aegis/ruptura", _break_age / BREAK_TIME, Vector2.ZERO, Vector2(d, d * 0.9), Color(tint, EmberfallVfxArt.flash_alpha()))

func _draw() -> void:
	if _shown <= 0.0 or not is_instance_valid(game_ref):
		return
	if _sprite_layer:
		_draw_highlights()
		return
	var color := AbilityCatalog.color("aegis")
	if evolved:
		color = EmberfallFx.evolved_color(color)
	var charges: int = game_ref.shield_charges()
	for layer in maxi(charges, 1):
		var r := (RADIUS + layer * 7.0) * (0.85 + 0.15 * _shown)
		var points := _hexagon(r, _time * 0.4 * (1.0 if layer == 0 else -1.0))
		draw_colored_polygon(points, Color(color, 0.12 * _shown))
		points.append(points[0])
		draw_polyline(points, Color(color, 0.25 * _shown), 7.0)
		draw_polyline(points, Color(color.lightened(0.3), 0.8 * _shown), 2.5)
		# A highlight that runs around the edge so the shield feels alive.
		var k := fposmod(_time * 0.8 + layer * 0.5, 1.0) * 6.0
		var i := int(k)
		var spot := points[i].lerp(points[i + 1], k - i)
		spot = Vector2(round(spot.x / 2.0) * 2.0, round(spot.y / 2.0) * 2.0)
		draw_rect(Rect2(spot - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(1, 1, 1, 0.95 * _shown))
		EmberfallFx.glow(self, spot, 14.0, color, 0.6 * _shown)
	if _break_flash > 0.0:
		for i in 8:
			var dir := Vector2.RIGHT.rotated(TAU * float(i) / 8.0 + _time * 0.4)
			var at := dir * (RADIUS + 7.0 + (1.0 - _break_flash) * 18.0)
			draw_rect(Rect2(at - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(1, 1, 1, _break_flash))

## With the sprite: a soft glow and a highlight running around the rim.
func _draw_highlights() -> void:
	var color := AbilityCatalog.color("aegis")
	if evolved:
		color = EmberfallFx.evolved_color(color)
	for layer in maxi(game_ref.shield_charges(), 1):
		var r := _layer_radius(layer)
		var a := _time * 0.8 * TAU * (1.0 if layer == 0 else -1.0)
		var spot := Vector2(cos(a) * r * 0.94, sin(a) * r * 0.9 * 0.94)
		spot = Vector2(round(spot.x / 2.0) * 2.0, round(spot.y / 2.0) * 2.0)
		EmberfallFx.glow(self, spot, 14.0, color, 0.6 * _shown)

func _hexagon(r: float, spin: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		var a := spin + TAU * float(i) / 6.0
		points.append(Vector2(cos(a) * r, sin(a) * r * 0.9))
	return points
