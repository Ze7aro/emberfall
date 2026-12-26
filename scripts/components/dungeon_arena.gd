class_name EmberfallDungeonArena
extends Node2D

## Daily-dungeon map: a small closed arena instead of the endless field.
## The theme's "arena" (ChapterCatalog) picks one of two styles:
## - "portals" (Catacumbas): walls all round and a portal in the middle of
##   each wall; every enemy comes out of a portal and the boss drops from the
##   sky, leaving a crater.
## - "rifts" (Obsidiana): a ring of obsidian rocks over the void; enemies come
##   out of rifts (grieta_vacio) that open and close anywhere on the map, and
##   the boss tears a big one open.
## Art comes from the theme's decor folder. Pieces not delivered yet (walls,
## corners, portals, crater) are drawn here until they are.
##
## Not saved with the run: the arena is rebuilt from the theme, and a boss
## still arriving when the run was saved arrives again on resume.

const HALF := Vector2(520.0, 760.0) # walkable half size (world px)
const WALL := 46.0
const PORTAL_SIZE := 92.0
const RIFT_SIZE := 96.0
const BOSS_RIFT_SCALE := 3.0
const BORDER_PROP_SIZE := 104.0
const FIELD_PROP_SIZE := 64.0
const FIELD_PROPS := 8
## Rifts: how far from the hero they may open, and how many enemies each lets out.
const RIFT_MIN_DISTANCE := 220.0
const RIFT_MAX_DISTANCE := 560.0
const RIFT_MAX_PENDING := 3
const RIFT_MAX_LIVE := 6
## Boss arrival.
const BOSS_FALL_WARNING := 1.4
const BOSS_FALL_TIME := 0.4
const BOSS_FALL_HEIGHT := 760.0
const BOSS_LANDING_PUSH := 120.0
const BOSS_RIFT_OPEN := 1.6
const BOSS_EMERGE := 0.6
const BOSS_DISTANCE := 260.0
const OUTSIDE := Color(0.012, 0.008, 0.025)

var style := ""
var rect := Rect2(-HALF, HALF * 2.0)
var portals: Array[Vector2] = []
var game: Node2D
var _chapter := 0
var _glow := Color.WHITE
var _art := {} # file stem -> Texture2D (only what the theme folder has)
var _portal_nodes: Array[ArenaPortal] = []
var _rifts: Array[ArenaRift] = []
var _boss_rift: ArenaRift
var _boss_mark: ArenaBossMark
## Boss arrival: "" (none), "warning"/"falling" (portals), "opening"/"emerging" (rifts).
var _boss_stage := ""
var _boss_clock := 0.0
var _boss_at := Vector2.ZERO
var _boss: Node2D

func setup(world: Node2D, chapter: int) -> void:
	game = world
	_chapter = chapter
	style = ChapterCatalog.arena_style(chapter)
	_glow = ChapterCatalog.glow(chapter)
	z_index = -96
	var folder := ChapterCatalog.decor_dir(chapter)
	for file_name in ["muro_horizontal", "muro_vertical", "esquina", "portal", "portal_activo", "crater_luz", "grieta_vacio"] \
			+ ChapterCatalog.arena_decor(chapter, "arena_border") + ChapterCatalog.arena_decor(chapter, "arena_field"):
		var path := folder + str(file_name) + ".png"
		if ResourceLoader.exists(path):
			_art[str(file_name)] = load(path) as Texture2D
	portals.clear()
	if style == "portals":
		portals.assign([Vector2(0, rect.position.y + 34.0), Vector2(0, rect.end.y - 34.0),
			Vector2(rect.position.x + 34.0, 0), Vector2(rect.end.x - 34.0, 0)])

func _ready() -> void:
	_build_walls()
	_build_wall_art()
	for at in portals:
		var portal := ArenaPortal.new()
		portal.position = at
		portal.glow = _glow
		portal.closed_art = _art.get("portal")
		portal.open_art = _art.get("portal_activo")
		portal.z_index = -97
		portal.z_as_relative = false
		add_child(portal)
		_portal_nodes.append(portal)
	_place_props()
	queue_redraw()

## The camera never shows much past the edge.
func camera_rect() -> Rect2:
	return rect.grow(WALL + 110.0)

func contains(point: Vector2) -> bool:
	return rect.has_point(point)

func clamp_inside(point: Vector2, margin := 0.0) -> Vector2:
	var inner := rect.grow(-margin)
	return point.clamp(inner.position, inner.end)

# --- Enemies --------------------------------------------------------------------

## Where every regular enemy, élite and wave comes from in an arena.
func summon(archetype: int, elite_tier := 0) -> void:
	if style == "portals":
		_from_portal(archetype, elite_tier)
	else:
		_rift_for_summon().pending.append([archetype, elite_tier])

func _from_portal(archetype: int, elite_tier: int) -> void:
	var hero: Vector2 = game.player.position if is_instance_valid(game.player) else Vector2.ZERO
	# Far portals more often, so enemies don't pop out next to the hero.
	var total := 0.0
	var weights: Array[float] = []
	for at in portals:
		var w := maxf(at.distance_to(hero) - 150.0, 20.0)
		weights.append(w)
		total += w
	var roll := randf() * total
	var index := 0
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0:
			index = i
			break
	var at: Vector2 = portals[index]
	var inward := (-at).normalized()
	var spot := at + inward * 26.0 + inward.orthogonal() * randf_range(-22.0, 22.0)
	_portal_nodes[index].flash()
	game._spawn_enemy_at(spot, archetype, elite_tier)

## A rift still opening with room takes the summon; otherwise a new one
## opens (up to RIFT_MAX_LIVE), else the least busy rift takes it.
func _rift_for_summon() -> ArenaRift:
	_rifts.assign(_rifts.filter(func(r: ArenaRift) -> bool: return is_instance_valid(r) and not r.closing()))
	for rift in _rifts:
		if rift.accepting() and rift.pending.size() < RIFT_MAX_PENDING:
			return rift
	if _rifts.size() < RIFT_MAX_LIVE:
		var rift := _open_rift(_rift_point(), RIFT_SIZE)
		_rifts.append(rift)
		return rift
	var best: ArenaRift = _rifts[0]
	for rift in _rifts:
		if rift.pending.size() < best.pending.size():
			best = rift
	return best

## The boss is coming: whoever was still to come out of a rift no longer does.
func cancel_summons() -> void:
	for rift in _rifts:
		if is_instance_valid(rift):
			rift.pending.clear()

func _rift_point() -> Vector2:
	var hero: Vector2 = game.player.position if is_instance_valid(game.player) else Vector2.ZERO
	var best := clamp_inside(hero + Vector2.from_angle(randf() * TAU) * RIFT_MIN_DISTANCE, 70.0)
	for attempt in 16:
		var at := Vector2(randf_range(rect.position.x + 70.0, rect.end.x - 70.0), randf_range(rect.position.y + 70.0, rect.end.y - 70.0))
		var distance := at.distance_to(hero)
		if distance < RIFT_MIN_DISTANCE or distance > RIFT_MAX_DISTANCE:
			continue
		var crowded := false
		for rift in _rifts:
			if rift.position.distance_to(at) < 130.0:
				crowded = true
				break
		if not crowded:
			return at
		best = at
	return best

func _open_rift(at: Vector2, size: float) -> ArenaRift:
	var rift := ArenaRift.new()
	rift.position = at
	rift.size = size
	rift.art = _art.get("grieta_vacio")
	rift.glow = _glow
	rift.z_index = -97
	rift.z_as_relative = false
	rift.release = func(spot: Vector2, archetype: int, tier: int) -> void:
		if is_instance_valid(game):
			game._spawn_enemy_at(clamp_inside(spot, 20.0), archetype, tier)
	add_child(rift)
	return rift

func rifts_alive() -> int:
	return _rifts.filter(func(r: ArenaRift) -> bool: return is_instance_valid(r)).size()

# --- Boss -----------------------------------------------------------------------

func boss_arriving() -> bool:
	return _boss_stage != ""

## Starts the boss's entrance; the world creates the boss when it lands
## (portals) or when the rift is open (rifts), through _create_boss().
func boss_entrance() -> void:
	if _boss_stage != "":
		return
	var hero: Vector2 = game.player.position if is_instance_valid(game.player) else Vector2.ZERO
	_boss_at = clamp_inside(hero + Vector2.from_angle(randf() * TAU) * BOSS_DISTANCE, 110.0)
	if _boss_at.distance_to(hero) < 140.0:
		_boss_at = clamp_inside(-hero.normalized() * BOSS_DISTANCE if hero.length() > 1.0 else Vector2(0, -BOSS_DISTANCE), 110.0)
	_boss_clock = 0.0
	if style == "portals":
		_boss_stage = "warning"
		_boss_mark = ArenaBossMark.new()
		_boss_mark.position = _boss_at
		_boss_mark.glow = _glow
		_boss_mark.crater_art = _art.get("crater_luz")
		_boss_mark.warning_time = BOSS_FALL_WARNING + BOSS_FALL_TIME
		_boss_mark.z_index = -97
		_boss_mark.z_as_relative = false
		add_child(_boss_mark)
		SfxPlayer.play("boss/boss_telegraph.wav", false)
	else:
		_boss_stage = "opening"
		_boss_rift = _open_rift(_boss_at, RIFT_SIZE * BOSS_RIFT_SCALE)
		_boss_rift.hold_open = true
		_boss_rift.telegraph_time = 0.0
		_boss_rift.open_time = BOSS_RIFT_OPEN
		_shake(BOSS_RIFT_OPEN, 5.0)
		SfxPlayer.play("boss/boss_telegraph.wav", false)

## A boss restored from a saved run: its rift (rifts style) opens again.
func attach_boss(boss: Node2D) -> void:
	_boss = boss
	if style == "rifts" and _boss_rift == null:
		_boss_rift = _open_rift(boss.position, RIFT_SIZE * BOSS_RIFT_SCALE)
		_boss_rift.hold_open = true
		_boss_rift.telegraph_time = 0.0

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing" or not is_instance_valid(game):
		return
	# The walls stop the hero; this only catches a push through them.
	if is_instance_valid(game.player):
		game.player.position = clamp_inside(game.player.position, -40.0)
	if is_instance_valid(_boss):
		if _boss_stage == "":
			_boss.position = clamp_inside(_boss.position, 30.0)
	elif _boss_rift != null and is_instance_valid(_boss_rift) and _boss_stage == "":
		_boss_rift.hold_open = false # the boss is gone: its rift closes
		_boss_rift = null
	_tick_boss(delta)

func _tick_boss(delta: float) -> void:
	if _boss_stage == "":
		return
	_boss_clock += delta
	match _boss_stage:
		"warning":
			if _boss_clock >= BOSS_FALL_WARNING:
				_boss = game._create_boss(_boss_at + Vector2(0, -BOSS_FALL_HEIGHT))
				_hold(_boss, true)
				_boss_stage = "falling"
				_boss_clock = 0.0
		"falling":
			var t := clampf(_boss_clock / BOSS_FALL_TIME, 0.0, 1.0)
			if is_instance_valid(_boss):
				_boss.position = _boss_at + Vector2(0, -BOSS_FALL_HEIGHT * (1.0 - t * t))
			if t >= 1.0:
				_land()
		"opening":
			if _boss_clock >= BOSS_RIFT_OPEN:
				_boss = game._create_boss(_boss_at)
				_hold(_boss, true)
				_boss.scale = Vector2(0.3, 0.3)
				_boss.modulate.a = 0.0
				_boss_stage = "emerging"
				_boss_clock = 0.0
		"emerging":
			var t := clampf(_boss_clock / BOSS_EMERGE, 0.0, 1.0)
			if is_instance_valid(_boss):
				_boss.scale = Vector2.ONE * lerpf(0.3, 1.0, t)
				_boss.modulate.a = t
			if t >= 1.0:
				if is_instance_valid(_boss):
					_boss.scale = Vector2.ONE
					_boss.modulate.a = 1.0
					_hold(_boss, false)
				game.spawn_ring(_boss_at, _glow, 150.0, 0.5, 6.0)
				_boss_stage = ""

func _land() -> void:
	_boss_stage = ""
	if is_instance_valid(_boss):
		_boss.position = _boss_at
		_hold(_boss, false)
	if is_instance_valid(_boss_mark):
		_boss_mark.land()
	SfxPlayer.play("boss/boss_impact.wav", false)
	_shake(0.35, 9.0)
	game.spawn_ring(_boss_at, _glow, 170.0, 0.45, 8.0)
	game.spawn_sparks(_boss_at, _glow, 26, 320.0, true)
	if is_instance_valid(game.player):
		var away: Vector2 = game.player.position - _boss_at
		if away.length() < BOSS_LANDING_PUSH:
			var dir := away.normalized() if away.length() > 1.0 else Vector2.DOWN
			game.player.position = clamp_inside(_boss_at + dir * BOSS_LANDING_PUSH)

## A boss in the air (or still in the rift) neither moves nor hurts.
func _hold(boss: Node2D, held: bool) -> void:
	if not is_instance_valid(boss):
		return
	boss.set_physics_process(not held)
	boss.set_process(not held)

func _shake(time: float, strength: float) -> void:
	if is_instance_valid(game.player) and game.player.has_method("shake"):
		game.player.shake(time, strength)

# --- Map ----------------------------------------------------------------------

## Invisible walls just outside the walkable rect (layer 1, like solid decor).
func _build_walls() -> void:
	var thick := 200.0
	var outer := rect.grow(thick)
	for side in [
		Rect2(outer.position, Vector2(outer.size.x, thick)),
		Rect2(Vector2(outer.position.x, rect.end.y), Vector2(outer.size.x, thick)),
		Rect2(Vector2(outer.position.x, rect.position.y), Vector2(thick, rect.size.y)),
		Rect2(Vector2(rect.end.x, rect.position.y), Vector2(thick, rect.size.y)),
	]:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = (side as Rect2).size
		shape.shape = box
		shape.position = (side as Rect2).get_center()
		body.add_child(shape)
		add_child(body)

## The user's wall pieces, tiled along each side, when they exist.
func _build_wall_art() -> void:
	if style != "portals" or not (_art.has("muro_horizontal") and _art.has("muro_vertical")):
		return
	var edge := rect.grow(WALL)
	_tile_wall(_art["muro_horizontal"], Rect2(edge.position, Vector2(edge.size.x, WALL)), false)
	_tile_wall(_art["muro_horizontal"], Rect2(Vector2(edge.position.x, rect.end.y), Vector2(edge.size.x, WALL)), false)
	_tile_wall(_art["muro_vertical"], Rect2(Vector2(edge.position.x, rect.position.y), Vector2(WALL, rect.size.y)), true)
	_tile_wall(_art["muro_vertical"], Rect2(Vector2(rect.end.x, rect.position.y), Vector2(WALL, rect.size.y)), true)
	if _art.has("esquina"):
		for corner in [edge.position, Vector2(edge.end.x - WALL, edge.position.y), Vector2(edge.position.x, edge.end.y - WALL), edge.end - Vector2(WALL, WALL)]:
			var piece := Sprite2D.new()
			piece.texture = _art["esquina"]
			piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var k := WALL * 1.4 / float(piece.texture.get_width())
			piece.scale = Vector2(k, k)
			piece.position = corner + Vector2(WALL, WALL) * 0.5
			add_child(piece)

func _tile_wall(texture: Texture2D, area: Rect2, vertical: bool) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sprite.centered = false
	var k := WALL / float(texture.get_width() if vertical else texture.get_height())
	sprite.scale = Vector2(k, k)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2.ZERO, area.size / k)
	sprite.position = area.position
	add_child(sprite)

## Border props line the edge; field props are scattered over the middle.
## Same layout every run (seeded by the theme).
func _place_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_chapter)
	var border: Array = ChapterCatalog.arena_decor(_chapter, "arena_border").filter(func(n: Variant) -> bool: return _art.has(str(n)))
	var field: Array = ChapterCatalog.arena_decor(_chapter, "arena_field").filter(func(n: Variant) -> bool: return _art.has(str(n)))
	if not border.is_empty():
		var spots := _border_spots(rng)
		for i in spots.size():
			var prop_name := str(border[i % border.size()])
			game.ground.place_decor(spots[i], EmberfallBiomeGround.decor_kind(prop_name), _art[prop_name], BORDER_PROP_SIZE * rng.randf_range(0.9, 1.1), rng.randf() < 0.5)
	if field.is_empty():
		return
	var placed: Array[Vector2] = []
	for attempt in FIELD_PROPS * 12:
		if placed.size() >= FIELD_PROPS:
			break
		var at := Vector2(rng.randf_range(rect.position.x + 110.0, rect.end.x - 110.0), rng.randf_range(rect.position.y + 110.0, rect.end.y - 110.0))
		if at.length() < 190.0:
			continue
		var clear := true
		for other in placed + portals:
			if at.distance_to(other) < 150.0:
				clear = false
				break
		if not clear:
			continue
		placed.append(at)
		var prop_name := str(field[placed.size() % field.size()])
		game.ground.place_decor(at, EmberfallBiomeGround.decor_kind(prop_name), _art[prop_name], FIELD_PROP_SIZE * rng.randf_range(0.85, 1.15), rng.randf() < 0.5)

## Points along the edge: inside the walls (portals), or right on the edge
## to form the rock ring over the void (rifts). Portals stay clear.
func _border_spots(rng: RandomNumberGenerator) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var inset := 30.0 if style == "portals" else -6.0
	var line := rect.grow(-inset)
	var step := 170.0 if style == "portals" else 92.0
	var sides := [[line.position, Vector2(line.end.x, line.position.y)], [Vector2(line.position.x, line.end.y), line.end],
		[line.position, Vector2(line.position.x, line.end.y)], [Vector2(line.end.x, line.position.y), line.end]]
	for side in sides:
		var from: Vector2 = side[0]
		var to: Vector2 = side[1]
		var count := maxi(2, int(from.distance_to(to) / step))
		for i in count + 1:
			var at := from.lerp(to, float(i) / count)
			if style == "rifts":
				at += Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0))
			var clear := true
			for portal in portals:
				if at.distance_to(portal) < 120.0:
					clear = false
			for other in spots:
				if at.distance_to(other) < step * 0.6:
					clear = false
			if clear:
				spots.append(at)
	return spots

## Outside the arena is dark: a wall band (until the wall art exists) for
## portals, a soft fade into the void for rifts.
func _draw() -> void:
	var far := rect.grow(4000.0)
	if style == "portals":
		var edge := rect.grow(WALL)
		_draw_frame(far, edge, OUTSIDE)
		if not (_art.has("muro_horizontal") and _art.has("muro_vertical")):
			_draw_placeholder_walls(edge)
	else:
		var fade_out := rect.grow(90.0)
		_draw_frame(far, fade_out, OUTSIDE)
		_draw_fade(rect.grow(10.0), fade_out, Color(OUTSIDE, 0.0), OUTSIDE)

func _draw_frame(outer: Rect2, inner: Rect2, color: Color) -> void:
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, inner.position.y - outer.position.y)), color)
	draw_rect(Rect2(Vector2(outer.position.x, inner.end.y), Vector2(outer.size.x, outer.end.y - inner.end.y)), color)
	draw_rect(Rect2(Vector2(outer.position.x, inner.position.y), Vector2(inner.position.x - outer.position.x, inner.size.y)), color)
	draw_rect(Rect2(Vector2(inner.end.x, inner.position.y), Vector2(outer.end.x - inner.end.x, inner.size.y)), color)

## Four trapezoids from `inner` (color a) to `outer` (color b).
func _draw_fade(inner: Rect2, outer: Rect2, a: Color, b: Color) -> void:
	var i0 := inner.position
	var i1 := Vector2(inner.end.x, inner.position.y)
	var i2 := inner.end
	var i3 := Vector2(inner.position.x, inner.end.y)
	var o0 := outer.position
	var o1 := Vector2(outer.end.x, outer.position.y)
	var o2 := outer.end
	var o3 := Vector2(outer.position.x, outer.end.y)
	for quad in [[i0, i1, o1, o0], [i1, i2, o2, o1], [i2, i3, o3, o2], [i3, i0, o0, o3]]:
		draw_polygon(PackedVector2Array(quad), PackedColorArray([a, a, b, b]))

## Crimson stone blocks with a gold trim on the inner edge.
func _draw_placeholder_walls(edge: Rect2) -> void:
	var stone := Color("3b141a")
	var seam := Color("230a0e")
	var trim := Color("c9a24a")
	_draw_frame(edge, rect, stone)
	var block := 38.0
	var x := edge.position.x
	while x < edge.end.x:
		draw_line(Vector2(x, edge.position.y), Vector2(x, rect.position.y), seam, 2.0)
		draw_line(Vector2(x + block * 0.5, rect.end.y), Vector2(x + block * 0.5, edge.end.y), seam, 2.0)
		x += block
	var y := rect.position.y
	while y < rect.end.y:
		draw_line(Vector2(edge.position.x, y), Vector2(rect.position.x, y), seam, 2.0)
		draw_line(Vector2(rect.end.x, y + block * 0.5), Vector2(edge.end.x, y + block * 0.5), seam, 2.0)
		y += block
	draw_rect(rect.grow(2.0), trim, false, 3.0)
	draw_rect(edge, Color(trim, 0.45), false, 2.0)

# --- Visual pieces --------------------------------------------------------------

## A floor portal: always visible, brighter for a moment when an enemy comes out.
class ArenaPortal extends Node2D:
	var glow := Color.WHITE
	var closed_art: Texture2D
	var open_art: Texture2D
	var _flash := 0.0
	var _time := 0.0

	func flash() -> void:
		_flash = 0.6

	func _process(delta: float) -> void:
		_time += delta
		_flash = maxf(0.0, _flash - delta)
		queue_redraw()

	func _draw() -> void:
		var half := PORTAL_SIZE * 0.5
		var lit := _flash / 0.6
		var pulse := 0.5 + 0.5 * sin(_time * 2.4)
		draw_circle(Vector2.ZERO, half * (1.15 + 0.25 * lit), Color(glow, 0.10 + 0.08 * pulse + 0.25 * lit))
		var art := open_art if lit > 0.0 and open_art != null else closed_art
		if art != null:
			draw_texture_rect(art, Rect2(-half, -half, PORTAL_SIZE, PORTAL_SIZE), false)
			return
		draw_circle(Vector2.ZERO, half, Color("3b141a"))
		draw_arc(Vector2.ZERO, half, 0.0, TAU, 40, Color("c9a24a"), 4.0)
		for i in 8:
			draw_circle(Vector2.from_angle(TAU * i / 8.0) * (half - 1.0), 4.0, Color("f2d27a"))
		draw_circle(Vector2.ZERO, half * 0.72, Color(glow.darkened(0.55), 1.0))
		draw_circle(Vector2.ZERO, half * (0.45 + 0.1 * pulse + 0.2 * lit), Color(1.0, 0.95, 0.75, 0.55 + 0.4 * lit))
		if lit > 0.0:
			for i in 8:
				var dir := Vector2.from_angle(TAU * i / 8.0 + _time)
				draw_line(dir * half * 0.6, dir * half * (1.1 + 0.5 * lit), Color(1.0, 0.9, 0.6, lit), 3.0)

## A rift that opens, lets its enemies out and closes again. A boss rift
## (hold_open) stays open until its boss is gone.
class ArenaRift extends Node2D:
	var size := RIFT_SIZE
	var art: Texture2D
	var glow := Color.WHITE
	var pending: Array = [] # [archetype, elite tier]
	var release: Callable
	var hold_open := false
	var telegraph_time := 0.9
	var open_time := 0.25
	const CLOSE_TIME := 0.35
	const RELEASE_GAP := 0.15
	const MIN_OPEN := 0.5
	var _phase := 0 # 0 telegraph, 1 opening, 2 open, 3 closing
	var _clock := 0.0
	var _release_clock := 0.0
	var _open_for := 0.0
	var _time := 0.0

	func accepting() -> bool:
		return _phase <= 1

	func closing() -> bool:
		return _phase == 3

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _physics_process(delta: float) -> void:
		if GameState.screen != "playing":
			return
		_clock += delta
		match _phase:
			0:
				if _clock >= telegraph_time:
					_phase = 1
					_clock = 0.0
			1:
				if _clock >= open_time:
					_phase = 2
					_clock = 0.0
			2:
				_open_for += delta
				_release_clock -= delta
				if not pending.is_empty() and _release_clock <= 0.0:
					_release_clock = RELEASE_GAP
					var next: Array = pending.pop_front()
					if release.is_valid():
						release.call(position + Vector2.from_angle(randf() * TAU) * size * 0.18, int(next[0]), int(next[1]))
				if pending.is_empty() and not hold_open and _open_for >= MIN_OPEN:
					_phase = 3
					_clock = 0.0
			3:
				if _clock >= CLOSE_TIME:
					queue_free()

	## 0..1 how open it is; the telegraph is a thin pulsing slit.
	func _openness() -> float:
		match _phase:
			0:
				return 0.12
			1:
				return lerpf(0.12, 1.0, clampf(_clock / maxf(open_time, 0.01), 0.0, 1.0))
			3:
				return lerpf(1.0, 0.0, clampf(_clock / CLOSE_TIME, 0.0, 1.0))
		return 1.0

	func _draw() -> void:
		var open := _openness()
		var pulse := 0.5 + 0.5 * sin(_time * (9.0 if _phase == 0 else 3.0))
		var half := size * 0.5
		var big := size > RIFT_SIZE * 1.5 # the boss's: a softer, tighter glow
		draw_circle(Vector2.ZERO, half * ((0.45 + 0.35 * open) if big else (0.6 + 0.6 * open)), Color(glow, (0.07 if big else 0.12) * (1.0 + pulse) * maxf(open, 0.4)))
		if _phase == 0:
			# Warning: a bright pulsing slit and a ring where it will open.
			draw_arc(Vector2.ZERO, half * 0.62, 0.0, TAU, 32, Color(glow, 0.35 + 0.45 * pulse), 2.5)
			open = 0.22 + 0.08 * pulse
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(lerpf(0.75, 1.0, open), open))
		if art != null:
			draw_texture_rect(art, Rect2(-half, -half, size, size), false, Color(1.3, 1.2, 1.5, 0.7 + 0.3 * pulse) if _phase == 0 else Color.WHITE)
		else:
			draw_circle(Vector2.ZERO, half * 0.7, Color(0.05, 0.0, 0.12))
			draw_arc(Vector2.ZERO, half * 0.7, 0.0, TAU, 32, glow, 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Where the boss lands: a shadow that grows, then the crater it leaves.
class ArenaBossMark extends Node2D:
	var glow := Color.WHITE
	var crater_art: Texture2D
	var warning_time := 1.8
	const SIZE := 190.0
	var _clock := 0.0
	var _landed := false
	var _cracks: Array = []

	func land() -> void:
		_landed = true
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 9:
			var angle := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
			var mid := Vector2.from_angle(angle + rng.randf_range(-0.25, 0.25)) * SIZE * rng.randf_range(0.22, 0.32)
			_cracks.append([mid, Vector2.from_angle(angle) * SIZE * rng.randf_range(0.38, 0.5)])
		queue_redraw()

	func _process(delta: float) -> void:
		if not _landed:
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		var half := SIZE * 0.5
		if not _landed:
			var t := clampf(_clock / warning_time, 0.0, 1.0)
			draw_circle(Vector2.ZERO, half * lerpf(0.2, 0.75, t), Color(0, 0, 0, 0.25 + 0.4 * t))
			draw_arc(Vector2.ZERO, half * 0.8, 0.0, TAU, 48, Color(glow, 0.35 + 0.45 * (0.5 + 0.5 * sin(_clock * 12.0))), 3.0)
			return
		if crater_art != null:
			draw_texture_rect(crater_art, Rect2(-half, -half, SIZE, SIZE), false)
			return
		draw_circle(Vector2.ZERO, half * 0.62, Color(0.06, 0.02, 0.03, 0.85))
		draw_arc(Vector2.ZERO, half * 0.62, 0.0, TAU, 40, Color("5a1e24"), 6.0)
		for crack in _cracks:
			var mid: Vector2 = crack[0]
			var tip: Vector2 = crack[1]
			draw_polyline(PackedVector2Array([mid * 0.5, mid, tip]), Color(glow, 0.75), 2.5)
		draw_circle(Vector2.ZERO, half * 0.3, Color(glow, 0.25))
