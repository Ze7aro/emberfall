extends Control

## In-run HUD layer: a badge pinned to the screen edge for every chest,
## élite, mini-boss and boss that is out of view, with an arrow pointing at
## it, so the player can go find it. Targets back on screen lose their badge.

const CHEST_ICON := preload("res://assets/mundo/recolectables/cofre.png")
const EPIC_CHEST_ICON := preload("res://assets/mundo/recolectables/cofre_epico.png")
const ENEMY_ICON := preload("res://assets/ui/icons/espada.png")

const COLOR_CHEST := Color("e8b84a")
const COLOR_EPIC := Color("b07cff")
const COLOR_ELITE := Color("e8b84a")
const COLOR_MINIBOSS := Color("b07cff")
const COLOR_BOSS := Color("ff4a5a")
const BADGE_FILL := Color(0.06, 0.04, 0.10, 0.88)

## Edge insets in viewport px; the top one clears the XP bar, hearts and the
## build bar so badges never cover the HUD.
const EDGE_SIDE := 26.0
const EDGE_BOTTOM := 30.0
var edge_top := 150.0

var world: Node
var _time := 0.0

func setup(game_world: Node, top_inset: float) -> void:
	world = game_world
	edge_top = top_inset
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player):
		return
	if GameState.screen not in ["playing", "level_up", "paused"]:
		return
	var to_screen: Transform2D = world.get_viewport().get_canvas_transform()
	var screen := get_viewport_rect()
	var bounds := Rect2(Vector2(EDGE_SIDE, edge_top), screen.size - Vector2(EDGE_SIDE * 2.0, edge_top + EDGE_BOTTOM))
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return
	var center := bounds.get_center()
	for pickup in world.pickups:
		if not is_instance_valid(pickup) or pickup.collected:
			continue
		if pickup.kind == EmberfallPickup.Kind.CHEST:
			_marker(to_screen * pickup.global_position, screen, bounds, center, COLOR_CHEST, CHEST_ICON, 1.0)
		elif pickup.kind == EmberfallPickup.Kind.EPIC_CHEST:
			_marker(to_screen * pickup.global_position, screen, bounds, center, COLOR_EPIC, EPIC_CHEST_ICON, 1.0)
	for enemy in world.enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		if enemy.is_boss:
			_marker(to_screen * enemy.global_position, screen, bounds, center, COLOR_BOSS, ENEMY_ICON, 1.3)
		elif enemy.elite_tier >= 2:
			_marker(to_screen * enemy.global_position, screen, bounds, center, COLOR_MINIBOSS, ENEMY_ICON, 1.15)
		elif enemy.elite_tier == 1:
			_marker(to_screen * enemy.global_position, screen, bounds, center, COLOR_ELITE, ENEMY_ICON, 1.0)

## Draws one badge on the edge of `bounds`, along the line from the screen
## center to the target, plus an arrow on the side facing the target.
func _marker(target: Vector2, screen: Rect2, bounds: Rect2, center: Vector2, color: Color, icon: Texture2D, size_scale: float) -> void:
	if screen.grow(-4.0).has_point(target):
		return
	var dir := target - center
	if dir.length_squared() < 1.0:
		return
	var half := bounds.size * 0.5
	var t := INF
	if absf(dir.x) > 0.001:
		t = minf(t, half.x / absf(dir.x))
	if absf(dir.y) > 0.001:
		t = minf(t, half.y / absf(dir.y))
	var at := center + dir * t
	var radius := 15.0 * size_scale
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var facing := dir.normalized()
	# Arrow tip just past the badge rim.
	var tip := at + facing * (radius + 9.0)
	var side := facing.orthogonal() * 6.5 * size_scale
	var base := at + facing * (radius - 1.0)
	draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), color)
	draw_circle(at, radius + 2.0 + pulse * 2.0, Color(color, 0.25 + 0.2 * pulse))
	draw_circle(at, radius, BADGE_FILL)
	draw_arc(at, radius, 0.0, TAU, 32, color, 2.0, true)
	var icon_size := icon.get_size()
	var box := radius * 1.25
	var fit := box / maxf(icon_size.x, icon_size.y)
	var draw_size := icon_size * fit
	draw_texture_rect(icon, Rect2(at - draw_size * 0.5, draw_size), false)
