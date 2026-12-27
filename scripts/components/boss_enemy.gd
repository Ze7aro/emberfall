extends EmberfallEnemy
class_name EmberfallBoss

## One boss per campaign chapter, each with its own sprite and its own two
## telegraphed patterns (art and pattern spec:
## assets/Emberfall_Jefes_Simplificados/README.md). Every pattern shows a
## clear warning first, so losing reads as "I didn't move" rather than
## "I couldn't have known".
##
## - Coloso Rúnico (chapter 1): Embestida (line dash at the spot locked when
##   the warning starts) and Golpe al Suelo (ring around itself).
## - Guardián Hueco (chapter 2): Barrido (wide frontal arc) and Abanico Rúnico
##   (a fan of rune bolts).
## - Matriarca de Ceniza (chapter 3): Cono de Fuego (short frontal cone) and
##   Zonas Rúnicas (circles on the map that explode after a delay).
## - Glaciar Eterno (chapter 4) and Glaciar Arcano (chapter 5): the Guardián's
##   and the Matriarca's patterns, tougher: more life, less time between
##   attacks, and area attacks that take half of the ring they fight in.
##
## Each folder in ART_DIR has idle, attack_01, attack_02 and walk_00..02; the
## walk always looks right and plays while it chases.

enum Pattern { CHARGE, SLAM, SWEEP, RUNE_FAN, FIRE_CONE, ZONES }

## Kept under these names because game_world picks it per chapter.
## STANDARD = Coloso, HEAVY = Guardián, AGGRESSIVE = Matriarca.
## New variants go at the end: saved runs store the number.
enum Variant { STANDARD, HEAVY, AGGRESSIVE, GLACIAL, GLACIAL_ARCANE }

const ART_DIR := "res://assets/personajes/jefes/"
const VARIANT_INFO := {
	Variant.STANDARD: {
		"name": "Coloso Rúnico", "folder": "01_coloso_runico",
		"patterns": [Pattern.CHARGE, Pattern.SLAM],
		# Which way idle, attack_01 and attack_02 face in the art: -1 left, 0 symmetric, 1 right.
		"facing": [1, -1, 0],
		"drop": 0.08, # of its size, down, so the feet reach the shadow
	},
	Variant.HEAVY: {
		"name": "Guardián Hueco", "folder": "02_guardian_hueco",
		"patterns": [Pattern.SWEEP, Pattern.RUNE_FAN],
		"facing": [-1, -1, 1],
	},
	Variant.AGGRESSIVE: {
		"name": "Matriarca de Ceniza", "folder": "03_matriarca_ceniza",
		"patterns": [Pattern.FIRE_CONE, Pattern.ZONES],
		"facing": [0, 1, 0],
	},
	# "fallback": folder borrowed (with "tint") if the variant's own art is
	# missing; "facing" describes its own.
	Variant.GLACIAL: {
		"name": "Coloso del Glaciar", "folder": "04_glaciar",
		"patterns": [Pattern.SWEEP, Pattern.RUNE_FAN],
		"facing": [1, 1, 1],
		"drop": 0.087,
		"fallback": "02_guardian_hueco", "tint": Color(0.62, 0.86, 1.15),
	},
	Variant.GLACIAL_ARCANE: {
		"name": "Archimago Glacial", "folder": "05_glaciar_arcano",
		"patterns": [Pattern.FIRE_CONE, Pattern.ZONES],
		"facing": [1, 1, 0],
		"fallback": "03_matriarca_ceniza", "tint": Color(0.6, 0.8, 1.2),
	},
}

const SPRITE_SIZE := 185.0
const PATTERN_COOLDOWN := 3.4 # seconds spent chasing between attacks
## Long enough to walk out of the biggest area from its middle.
const TELEGRAPH_TIME := 1.1
const RECOVER_TIME := 0.55
const WARN_COLOR := Color(0.95, 0.40, 0.27)

## Glaciar bosses (ChapterCatalog.HARD_FROM): their arc, cone and zones take
## half of the boss ring. The half is always turned so that the hero is at most
## HALF_DEPTH from the safe side: it can be left on foot before it lands.
const HARD_TELEGRAPH_TIME := 1.0
const HARD_RECOVER_TIME := 0.35
const HALF_DEPTH := 150.0
const BossRing := preload("res://scripts/components/boss_ring.gd")

const CHARGE_SPEED := 480.0
const CHARGE_DURATION := 0.7
const CHARGE_REACH := 68.0 # half the width of the lane it hits
const CHARGE_DAMAGE := 3
const SLAM_RADIUS := 185.0
const SWEEP_RADIUS := 230.0
const SWEEP_HALF_ANGLE := 1.309 # 75°
const RUNE_COUNT := 5
const RUNE_SPREAD := 0.436 # 25°
const RUNE_SPEED := 240.0
const RUNE_DAMAGE := 2
const CONE_RADIUS := 270.0
const CONE_HALF_ANGLE := 0.628 # 36°
const ZONE_COUNT := 5
const ZONE_RADIUS := 85.0

var variant: int = Variant.STANDARD
var display_name := "Coloso Rúnico"
var pattern_cooldown := PATTERN_COOLDOWN
var telegraph_time := TELEGRAPH_TIME
var recover_time := RECOVER_TIME
var _hard := false
## The half of the ring under attack: its center (world), radius and side.
var _half_center := Vector2.ZERO
var _half_radius := BossRing.RADIUS
var _half_side := Vector2.RIGHT

var _patterns: Array = [Pattern.CHARGE, Pattern.SLAM]
var _facing: Array = [1, -1, 0]
var _poses: Array[Texture2D] = []
## Walk frames: "side" looks right; "front" and "back" are optional.
var _walk := {"side": [], "front": [], "back": []}
var _drop := 0.0
var _themed := false # no attack poses: it attacks with its walk views
var _tint := Color.WHITE
var _state := "chase" # chase, telegraph, charge, recover
var _pattern_clock := 0.0
var _pattern_index := 0 # 0 or 1 inside _patterns
var _current_pattern: int = Pattern.CHARGE
var _telegraph_elapsed := 0.0
var _locked_direction := Vector2.RIGHT
var _locked_target := Vector2.ZERO
var _charge_elapsed := 0.0
var _recover_elapsed := 0.0
var _look_right := true

## Called right after setup(), which only knows is_boss=true.
func configure_variant(new_variant: int) -> void:
	variant = new_variant
	var info: Dictionary = VARIANT_INFO.get(variant, VARIANT_INFO[Variant.STANDARD])
	display_name = str(info["name"])
	_patterns = info["patterns"]
	_facing = info["facing"]
	var folder := art_folder(variant)
	_tint = art_tint(variant)
	_poses.clear()
	for file in ["idle.png", "attack_01.png", "attack_02.png"]:
		_poses.append(load(folder + file) as Texture2D)
	_walk = {"side": _load_walk(folder), "front": _load_walk(folder + "front/"), "back": _load_walk(folder + "back/")}
	_themed = false
	_drop = float(info.get("drop", 0.0)) * SPRITE_SIZE
	match variant:
		Variant.HEAVY, Variant.GLACIAL: # tankier and slower, but hits a wide area
			hp = int(hp * 1.25)
			max_hp = hp
			move_speed *= 0.85
			pattern_cooldown = PATTERN_COOLDOWN * 1.1
		Variant.AGGRESSIVE, Variant.GLACIAL_ARCANE: # faster and attacks more often
			hp = int(hp * 1.1)
			max_hp = hp
			move_speed *= 1.1
			pattern_cooldown = PATTERN_COOLDOWN * 0.8
		_:
			pass
	_hard = variant in [Variant.GLACIAL, Variant.GLACIAL_ARCANE]
	if _hard:
		var arcane := variant == Variant.GLACIAL_ARCANE
		hp = int(hp * (3.0 if arcane else 2.5))
		max_hp = hp
		pattern_cooldown = PATTERN_COOLDOWN * (0.5 if arcane else 0.6)
		telegraph_time = HARD_TELEGRAPH_TIME
		recover_time = HARD_RECOVER_TIME

## A dungeon theme's boss: the side and front walks in `walk_folder` for
## everything, or `texture` if they are missing. The variant keeps its attacks
## and stats (configure_variant).
func use_art(texture: Texture2D, walk_folder: String = "") -> void:
	if texture == null:
		return
	_poses = [texture, texture, texture]
	_facing = [0, 0, 0] # both pictures look at the camera
	_walk = {"side": _load_walk(walk_folder + "side_right/"), "front": _load_walk(walk_folder + "front/"), "back": _load_walk(walk_folder + "back/")}
	_themed = true
	_drop = 0.0
	_tint = Color.WHITE

## res:// folder with the variant's idle/attack poses: its own, or the
## borrowed one while its art is missing.
static func art_folder(which: int) -> String:
	var info: Dictionary = VARIANT_INFO.get(which, VARIANT_INFO[Variant.STANDARD])
	var folder := ART_DIR + str(info["folder"]) + "/"
	if info.has("fallback") and not ResourceLoader.exists(folder + "idle.png"):
		folder = ART_DIR + str(info["fallback"]) + "/"
	return folder

## Files the boss of `chapter` is drawn with, for the loading screen.
static func chapter_art_paths(chapter: int) -> Array[String]:
	var folder := art_folder(int(Variant.get(ChapterCatalog.boss_variant_name(chapter), Variant.STANDARD)))
	var wanted: Array[String] = []
	for file in ["idle", "attack_01", "attack_02", "walk_00", "walk_01", "walk_02"]:
		wanted.append("%s%s.png" % [folder, file])
	for view in ["front", "back"]:
		for i in 3:
			wanted.append("%s%s/walk_%02d.png" % [folder, view, i])
	if ChapterCatalog.boss_art(chapter) != "":
		wanted.append(ChapterCatalog.boss_art(chapter))
		for view in ["side_right", "front", "back"]:
			for i in 3:
				wanted.append("%s%s/walk_%02d.png" % [ChapterCatalog.boss_walk(chapter), view, i])
	return wanted.filter(func(path: String): return ResourceLoader.exists(path))

## Color multiplied over the poses: ice blue on borrowed art, else white.
static func art_tint(which: int) -> Color:
	var info: Dictionary = VARIANT_INFO.get(which, VARIANT_INFO[Variant.STANDARD])
	if info.has("fallback") and not ResourceLoader.exists(ART_DIR + str(info["folder"]) + "/idle.png"):
		return info["tint"]
	return Color.WHITE

func to_snapshot() -> Dictionary:
	var data := super.to_snapshot()
	data["variant"] = variant
	data["pattern_clock"] = _pattern_clock
	data["pattern_index"] = _pattern_index
	data["in_pattern"] = _state != "chase"
	return data

## A boss saved mid-attack comes back chasing, with its next attack close:
## its warning plays again in full instead of landing an unannounced hit (and
## zones/runes in flight are not part of the snapshot).
func apply_snapshot(data: Dictionary) -> void:
	super.apply_snapshot(data)
	_state = "chase"
	_pattern_index = clampi(RunSnapshot.i(data.get("pattern_index"), 0), 0, 1)
	_pattern_clock = clampf(RunSnapshot.f(data.get("pattern_clock"), 0.0), 0.0, pattern_cooldown)
	if RunSnapshot.b(data.get("in_pattern"), false):
		_pattern_clock = pattern_cooldown * 0.5

func _physics_process(delta: float) -> void:
	if dead or not is_instance_valid(target) or GameState.screen != "playing":
		return
	hit_flash = maxf(0.0, hit_flash - delta * 7.0)
	_tick_status(delta)
	if dead:
		return
	match _state:
		"chase": _process_chase(delta)
		"telegraph": _process_telegraph(delta)
		"charge": _process_charge(delta)
		"recover": _process_recover(delta)
	queue_redraw()

func _process_chase(delta: float) -> void:
	var direction := global_position.direction_to(target.global_position)
	var speed_scale := 0.35 if freeze_timer > 0.0 else 1.0
	velocity = direction * move_speed * speed_scale
	move_and_slide()
	_look_right = target.global_position.x >= global_position.x
	_check_contact_damage(delta, contact_damage)
	_pattern_clock += delta
	if _pattern_clock >= pattern_cooldown:
		_pattern_clock = 0.0
		_begin_pattern()

## Alternates the two patterns, with a 30% chance to repeat one so the
## rhythm isn't fully predictable.
func _begin_pattern() -> void:
	if randf() > 0.3:
		_pattern_index = 1 - _pattern_index
	_current_pattern = int(_patterns[_pattern_index])
	_state = "telegraph"
	_telegraph_elapsed = 0.0
	velocity = Vector2.ZERO
	_locked_target = target.global_position
	_locked_direction = global_position.direction_to(_locked_target)
	if _locked_direction == Vector2.ZERO:
		_locked_direction = Vector2.RIGHT
	_look_right = _locked_direction.x >= 0.0
	if _hard:
		_choose_half()
	_view = CharacterAnimations.view_towards(_locked_direction, _view)
	SfxPlayer.play("boss/boss_telegraph.wav", false)
	if _current_pattern == Pattern.ZONES:
		_spawn_zones() # the zones carry their own warning

## Cuts the ring in two through its center, with the hero on the bad side.
func _choose_half() -> void:
	var ring: Node2D = game_ref.boss_ring() if is_instance_valid(game_ref) and game_ref.has_method("boss_ring") else null
	_half_center = ring.position if ring != null else global_position
	var hero := _locked_target - _half_center
	var far := hero.length()
	_half_side = hero / far if far > 0.0 else _locked_direction
	if far > HALF_DEPTH:
		var turn := acos(HALF_DEPTH / far)
		_half_side = _half_side.rotated(turn if randf() < 0.5 else -turn)

func _in_half() -> bool:
	var offset := target.global_position - _half_center
	return offset.length() <= _half_radius and offset.dot(_half_side) >= 0.0

func _process_telegraph(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	_check_contact_damage(delta, contact_damage)
	_telegraph_elapsed += delta
	if _telegraph_elapsed >= telegraph_time:
		_execute_pattern()

func _execute_pattern() -> void:
	match _current_pattern:
		Pattern.CHARGE:
			_charge_elapsed = 0.0
			_state = "charge"
			return
		Pattern.SLAM:
			if global_position.distance_to(target.global_position) < SLAM_RADIUS:
				target.area_damage()
			_spawn_fx(global_position, SLAM_RADIUS)
		Pattern.SWEEP:
			if _in_half() if _hard else _in_sector(SWEEP_RADIUS, SWEEP_HALF_ANGLE):
				target.area_damage()
		Pattern.RUNE_FAN:
			_fire_runes()
		Pattern.FIRE_CONE:
			if _in_half() if _hard else _in_sector(CONE_RADIUS, CONE_HALF_ANGLE):
				target.area_damage()
		Pattern.ZONES:
			pass
	SfxPlayer.play("boss/boss_impact.wav", false)
	_enter_recover()

func _process_charge(delta: float) -> void:
	velocity = _locked_direction * CHARGE_SPEED
	move_and_slide()
	_check_contact_damage(delta, CHARGE_DAMAGE, true, CHARGE_REACH)
	_charge_elapsed += delta
	if _charge_elapsed >= CHARGE_DURATION:
		_enter_recover()

func _enter_recover() -> void:
	_state = "recover"
	_recover_elapsed = 0.0

func _process_recover(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	_check_contact_damage(delta, contact_damage)
	_recover_elapsed += delta
	if _recover_elapsed >= recover_time:
		_state = "chase"

func _check_contact_damage(delta: float, amount: int, is_attack_pattern: bool = false, reach: float = CONTACT_RANGE) -> void:
	hit_clock = maxf(0.0, hit_clock - delta)
	if global_position.distance_to(target.global_position) < reach and hit_clock <= 0.0:
		hit_clock = 1.2
		target.damage(amount)
		if is_attack_pattern:
			SfxPlayer.play("boss/boss_impact.wav", false)

## True when the player stands inside the cone locked at telegraph start.
func _in_sector(radius: float, half_angle: float) -> bool:
	var to_player := target.global_position - global_position
	if to_player.length() > radius:
		return false
	return absf(_locked_direction.angle_to(to_player)) <= half_angle

func _fire_runes() -> void:
	if not is_instance_valid(game_ref):
		return
	var aim := global_position.direction_to(target.global_position)
	for i in RUNE_COUNT:
		var proj := EmberfallBossProjectile.new()
		proj.global_position = global_position
		proj.direction = aim.rotated(RUNE_SPREAD * (i - (RUNE_COUNT - 1) / 2.0))
		proj.speed = RUNE_SPEED
		proj.damage_amount = RUNE_DAMAGE
		proj.target = target
		proj.rune = true
		game_ref.add_child(proj)

## One zone on the player and the rest around them, so standing still is never safe.
func _spawn_zones() -> void:
	if not is_instance_valid(game_ref):
		return
	for at in _zone_points():
		var zone := EmberfallBossZone.new()
		zone.global_position = at
		zone.radius = ZONE_RADIUS
		zone.delay = telegraph_time + 0.4
		zone.target = target
		game_ref.add_child(zone)

func _zone_points() -> Array[Vector2]:
	var points: Array[Vector2] = [_locked_target]
	if _hard: # two rows that fill half of the ring
		for i in 3:
			points.append(_half_center + _half_side.rotated(deg_to_rad(-55.0 + 55.0 * i)) * 140.0)
		for i in 6:
			points.append(_half_center + _half_side.rotated(deg_to_rad(-75.0 + 30.0 * i)) * 320.0)
		return points
	var start_angle := randf() * TAU
	for i in ZONE_COUNT - 1:
		points.append(_locked_target + Vector2.from_angle(start_angle + TAU * i / (ZONE_COUNT - 1)) * randf_range(130.0, 175.0))
	return points

## Slam burst: reddish so it reads as enemy damage, not one of the player's.
func _spawn_fx(at: Vector2, radius: float) -> void:
	if is_instance_valid(game_ref) and game_ref.has_method("_spawn_burst_fx"):
		game_ref._spawn_burst_fx(at, radius, Color("ff5a4a"))

func _pose_index() -> int:
	if _state == "chase":
		return 0
	return 1 + _pattern_index

const BOSS_WALK_FPS := 5.0

## [texture, facing] on screen now: the walk while it chases (and always for
## a dungeon theme's boss), else the pose of its attack.
func _current_picture() -> Array:
	var side: Array = _walk["side"]
	var walking := _state == "chase" and velocity.length() > 5.0
	if side.size() == 3 and (walking or _themed):
		var sideways: bool = (_walk[_view] as Array).size() != 3 or _view == "side"
		var frames: Array = side if sideways else _walk[_view]
		return [frames[_walk_index(BOSS_WALK_FPS)], 1 if sideways else 0]
	var pose := _pose_index()
	return [_poses[pose] if pose < _poses.size() else null, int(_facing[pose])]

func _draw() -> void:
	if _state == "chase":
		_update_view()
	if _state == "telegraph":
		_draw_telegraph()
	elif _state == "recover":
		_draw_aftermath()
	var picture := _current_picture()
	var texture: Texture2D = picture[0]
	draw_set_transform(Vector2(0, SPRITE_SIZE * 0.36), 0.0, Vector2(1.0, 0.3))
	EmberfallShape.disc(self, Vector2.ZERO, SPRITE_SIZE * 0.32, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if texture:
		var facing: int = picture[1]
		var flip := (facing < 0 and _look_right) or (facing > 0 and not _look_right)
		var glow := 1.0 + hit_flash * (0.6 if GameState.reduce_motion else 2.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect(texture, Rect2(-SPRITE_SIZE / 2.0, -SPRITE_SIZE * 0.6 + _drop, SPRITE_SIZE, SPRITE_SIZE), false, _tint * Color(glow, glow, glow))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Name + health bar over the head (the HUD keeps the top of the screen
	# for the hero's own XP and hearts).
	var bar_width := 130.0
	var bar_height := 9.0
	var bar_y := -SPRITE_SIZE * 0.6 - 10.0
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(-bar_width / 2.0 - 2.0, bar_y - 2.0, bar_width + 4.0, bar_height + 4.0), Color(0.02, 0.02, 0.05, 0.9))
	draw_rect(Rect2(-bar_width / 2.0, bar_y, bar_width * ratio, bar_height), Color("d96168"))
	draw_rect(Rect2(-bar_width / 2.0, bar_y, bar_width * ratio, 3.0), Color(1.0, 0.62, 0.62, 0.8))
	var font := ThemeDB.fallback_font
	var label := Localization.t(display_name).to_upper()
	var font_size := 12
	var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var text_pos := Vector2(-text_width / 2.0, bar_y - 6.0)
	draw_string_outline(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.9))
	draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("ffd166"))
	draw_status_icons(Vector2(0, bar_y - 26.0))

func _draw_telegraph() -> void:
	var progress := clampf(_telegraph_elapsed / telegraph_time, 0.0, 1.0)
	var alpha := 0.25 + progress * 0.45
	if _hard and _current_pattern in [Pattern.SWEEP, Pattern.FIRE_CONE]:
		var color := _half_color()
		HalfSwipe.draw_half(self, _half_center - global_position, _half_side, _half_radius, Color(color, 0.13), Color(color, alpha + 0.2))
		HalfSwipe.draw_half(self, _half_center - global_position, _half_side, _half_radius * progress, Color(color, 0.17), Color.TRANSPARENT)
		return
	match _current_pattern:
		Pattern.CHARGE:
			var end := _locked_direction * CHARGE_SPEED * CHARGE_DURATION
			draw_line(Vector2.ZERO, end, Color(WARN_COLOR, alpha * 0.4), CHARGE_REACH * 2.0)
			draw_line(Vector2.ZERO, end * progress, Color(WARN_COLOR, alpha * 0.7), CHARGE_REACH * 2.0)
		Pattern.SLAM:
			EmberfallShape.disc(self, Vector2.ZERO, SLAM_RADIUS, Color(1.0, 0.5, 0.1, 0.10))
			EmberfallShape.disc(self, Vector2.ZERO, SLAM_RADIUS * progress, Color(1.0, 0.5, 0.1, 0.18))
			EmberfallShape.arc(self, Vector2.ZERO, SLAM_RADIUS, 0.0, TAU, Color(0.95, 0.63, 0.22, alpha), 3.0)
		Pattern.SWEEP:
			_draw_sector(SWEEP_RADIUS, SWEEP_HALF_ANGLE, Color(0.55, 0.3, 1.0, 0.10), Color(0.55, 0.3, 1.0, alpha))
			_draw_sector(SWEEP_RADIUS * progress, SWEEP_HALF_ANGLE, Color(0.55, 0.3, 1.0, 0.16), Color(0, 0, 0, 0))
		Pattern.RUNE_FAN:
			var aim := global_position.direction_to(target.global_position)
			for i in RUNE_COUNT:
				var dir := aim.rotated(RUNE_SPREAD * (i - (RUNE_COUNT - 1) / 2.0))
				draw_line(Vector2.ZERO, dir * 190.0, Color(0.55, 0.3, 1.0, alpha), 3.0)
		Pattern.FIRE_CONE:
			_draw_sector(CONE_RADIUS, CONE_HALF_ANGLE, Color(1.0, 0.5, 0.1, 0.10), Color(1.0, 0.55, 0.2, alpha))
			_draw_sector(CONE_RADIUS * progress, CONE_HALF_ANGLE, Color(1.0, 0.5, 0.1, 0.18), Color(0, 0, 0, 0))
		Pattern.ZONES:
			pass

## Short flash of the area that was just hit, so the player sees what landed.
func _draw_aftermath() -> void:
	var fade := 1.0 - clampf(_recover_elapsed / 0.3, 0.0, 1.0)
	if fade <= 0.0:
		return
	if _hard and _current_pattern in [Pattern.SWEEP, Pattern.FIRE_CONE]:
		HalfSwipe.draw_half(self, _half_center - global_position, _half_side, _half_radius, Color(_half_color().lightened(0.3), 0.45 * fade), Color(1, 1, 1, fade))
		return
	match _current_pattern:
		Pattern.SWEEP:
			_draw_sector(SWEEP_RADIUS, SWEEP_HALF_ANGLE, Color(0.62, 0.45, 1.0, 0.45 * fade), Color(0.85, 0.75, 1.0, fade))
		Pattern.FIRE_CONE:
			_draw_sector(CONE_RADIUS, CONE_HALF_ANGLE, Color(1.0, 0.55, 0.15, 0.55 * fade), Color(1.0, 0.85, 0.4, fade))

func _half_color() -> Color:
	return Color(0.55, 0.3, 1.0) if _current_pattern == Pattern.SWEEP else Color(1.0, 0.5, 0.1)

func _draw_sector(radius: float, half_angle: float, fill: Color, outline: Color) -> void:
	if radius <= 1.0:
		return
	var base := _locked_direction.angle()
	var points := PackedVector2Array([Vector2.ZERO])
	var steps := 16
	for i in steps + 1:
		var a := base - half_angle + 2.0 * half_angle * float(i) / float(steps)
		points.append(Vector2.from_angle(a) * radius)
	draw_colored_polygon(points, fill)
	if outline.a > 0.0:
		points.append(Vector2.ZERO)
		draw_polyline(points, outline, 2.5)
