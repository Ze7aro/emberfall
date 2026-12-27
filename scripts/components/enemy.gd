extends CharacterBody2D
class_name EmberfallEnemy

## STAGE-01: five archetypes so encounters can differ by more than enemy HP.
## CHASER is the original, unchanged behavior (also what bosses build on top
## of via their own state machine, which never reads `archetype`).
enum Archetype { CHASER, FAST, TANK, SHOOTER, CHARGER }

var hp := 30
var max_hp := 30
var move_speed := 80.0
var contact_damage := 10
var target: Node2D
var gold_value := 6
var hit_clock := 0.0
var dead := false
var is_boss := false
var game_ref: Node
var archetype: int = Archetype.CHASER
## 0 = regular, 1 = élite (drops a chest), 2 = mini-jefe (drops an epic chest).
var elite_tier := 0

const CONTACT_RANGE := 48.0 # matches the distance check in _check_contact

var poison_timer := 0.0
var poison_tick_clock := 0.0
var poison_damage := 0
## Who the poison / burn damage is credited to (ability or weapon id).
var poison_source := "poison"
var burn_source := "burn"
## Frasco Tóxico nivel 5: each poison tick while the enemy is still being
## re-poisoned adds a stack (up to the cap), and each stack multiplies the tick.
var poison_stacks := 1
var poison_stack_cap := 1
var _poison_refreshed := false
var burn_timer := 0.0
var burn_tick_clock := 0.0
var burn_damage := 0
var freeze_timer := 0.0
var _was_frozen := false # counted once for the weapon challenges
## Electrocutado (Cadena Eléctrica): the next hit taken deals +25%.
var shock_timer := 0.0
var hit_flash := 0.0
## Push from abilities (Eclipse Eterno, Bastión), decays on its own. Bosses
## ignore it — their state machine owns their movement.
var _knockback := Vector2.ZERO

# Shooter (tirador): holds a preferred distance and fires at the player
# instead of closing in for contact damage.
const SHOOTER_PREFERRED_RANGE := 260.0
const SHOOTER_FIRE_INTERVAL := 1.8
const SHOOTER_PROJECTILE_SPEED := 220.0
## The shooter looks at the hero from this long before each shot until
## SHOOTER_HOLD after it, even while backing off.
const SHOOTER_TURN := 0.3
const SHOOTER_HOLD := 0.2
var _shoot_clock := 0.0
## Heroic campaign: a second shot, aimed again, follows each one.
var _second_shot := false
## Direction it aims at while it shoots, or zero to face the way it walks.
var _aim_way := Vector2.ZERO

# Charger (cargador): chases normally, then periodically commits to a fast
# dash — a simpler, cheaper cousin of the boss's own charge pattern.
const CHARGER_INTERVAL := 3.0
const CHARGER_SPEED_MULT := 2.6
const CHARGER_DURATION := 0.5
var _charge_clock := 0.0
var _charging := false
var _charger_elapsed := 0.0
var _charger_direction := Vector2.RIGHT

## `pace` drives the speed when it must not grow with `difficulty` (heroic).
func setup(player: Node2D, difficulty: float, boss: bool = false, new_archetype: int = Archetype.CHASER, pace: float = -1.0) -> void:
	if pace < 0.0:
		pace = difficulty
	target = player
	is_boss = boss
	archetype = new_archetype
	_add_feet_collision()
	_add_layers()
	if is_boss:
		hp = int(900.0 * difficulty)
		move_speed = 52.0
		contact_damage = 2 # 1 full heart per hit, regardless of difficulty
		gold_value = 20
	else:
		match archetype:
			Archetype.FAST:
				hp = int(18.0 * difficulty)
				move_speed = 68.0 + pace * 10.0 + 70.0
				contact_damage = 1
			Archetype.TANK:
				hp = int(75.0 * difficulty)
				move_speed = maxf(40.0, 68.0 + pace * 10.0 - 35.0)
				contact_damage = 2
			Archetype.SHOOTER:
				hp = int(20.0 * difficulty)
				move_speed = 68.0 + pace * 10.0 - 8.0
				contact_damage = 1
			Archetype.CHARGER:
				hp = int(26.0 * difficulty)
				move_speed = 68.0 + pace * 10.0
				contact_damage = 1
			_:
				hp = int(30.0 * difficulty)
				move_speed = 68.0 + pace * 10.0
				contact_damage = 1
		gold_value = 1
	max_hp = hp

## move_and_slide plus a simple detour: after bumping into a prop the enemy
## walks along its edge for a moment (toward the side nearer the player)
## instead of pushing into it forever.
var _detour := Vector2.ZERO
var _detour_time := 0.0
func _move() -> void:
	if _detour_time > 0.0:
		_detour_time -= get_physics_process_delta_time()
		var speed := velocity.length()
		if speed > 1.0:
			velocity = (velocity / speed * 0.35 + _detour).normalized() * speed
	move_and_slide()
	if collision_mask != 0 and get_slide_collision_count() > 0 and is_instance_valid(target):
		var normal := get_slide_collision(0).get_normal()
		var along := normal.orthogonal()
		if along.dot(target.global_position - global_position) < 0.0:
			along = -along
		_detour = along
		_detour_time = 0.5

## Enemies bump into solid decor (layer 1) but not into each other or the
## player, as before. Bosses ignore decor so their charges and patterns
## never get stuck on a rock.
func _add_feet_collision() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 0 if is_boss else 1
	if is_boss:
		return
	var feet := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 9.0
	feet.shape = circle
	feet.position = Vector2(0, 12)
	add_child(feet)

const HalfSwipe := preload("res://scripts/components/half_swipe.gd")
## Extra life of the mini-bosses from ChapterCatalog.HARD_FROM on.
const HARD_MINIBOSS_HP := 2.5
var _swipe: HalfSwipe

## Mini-bosses from chapter 4 on: true while they are at their area attack.
func _tick_swipe(delta: float) -> bool:
	if elite_tier < 2 or not ChapterCatalog.is_hard(_chapter()):
		return false
	if _swipe == null:
		_swipe = HalfSwipe.new()
		add_child(_swipe)
	return _swipe.tick(self, delta)

## Élite / mini-jefe: same archetype behavior, much tougher, bigger and with
## a golden aura so it reads as "worth chasing" from across the screen.
func make_elite(tier: int) -> void:
	elite_tier = tier
	# A mini-boss is a tougher elite, but the campaign boss must take at least
	# twice as long to defeat (base boss: 900x difficulty; mini-boss: 450x).
	var hp_mult := 6.0 if tier >= 2 else 8.0
	hp = int(hp * hp_mult)
	max_hp = hp
	contact_damage += 1
	if tier >= 2 and ChapterCatalog.is_hard(_chapter()):
		hp = int(hp * HARD_MINIBOSS_HP)
		max_hp = hp
	move_speed *= 0.9 if tier >= 2 else 0.95
	gold_value *= 5 if tier >= 2 else 3

## RUN-RESUME: plain data for the run snapshot (no node references). Visual
## and transient detour/knockback state is left out on purpose.
func to_snapshot() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y], "arch": archetype, "elite": elite_tier, "boss": is_boss,
		"hp": hp, "max_hp": max_hp, "speed": move_speed, "contact": contact_damage, "gold": gold_value,
		"hit_clock": hit_clock, "poison": [poison_timer, poison_tick_clock, poison_damage, poison_stacks, poison_stack_cap, poison_source],
		"burn": [burn_timer, burn_tick_clock, burn_damage, burn_source], "freeze": freeze_timer, "frozen_once": _was_frozen,
		"shock": shock_timer, "shoot": _shoot_clock, "second_shot": _second_shot,
		"charge": [_charge_clock, _charging, _charger_elapsed, _charger_direction.x, _charger_direction.y],
	}

## Applied after setup() (and make_elite/configure_variant), before the enemy
## enters the tree: overrides the freshly rolled stats with the saved ones.
func apply_snapshot(data: Dictionary) -> void:
	max_hp = maxi(1, RunSnapshot.i(data.get("max_hp"), max_hp))
	hp = clampi(RunSnapshot.i(data.get("hp"), max_hp), 1, max_hp)
	move_speed = maxf(0.0, RunSnapshot.f(data.get("speed"), move_speed))
	contact_damage = maxi(0, RunSnapshot.i(data.get("contact"), contact_damage))
	gold_value = maxi(0, RunSnapshot.i(data.get("gold"), gold_value))
	hit_clock = maxf(0.0, RunSnapshot.f(data.get("hit_clock"), 0.0))
	var poison := RunSnapshot.arr(data.get("poison"), 6)
	poison_timer = maxf(0.0, RunSnapshot.f(poison[0], 0.0)); poison_tick_clock = RunSnapshot.f(poison[1], 0.0); poison_damage = maxi(0, RunSnapshot.i(poison[2], 0))
	# Saves from before stacking have no [3]/[4]: one stack, cap 1.
	poison_stack_cap = clampi(RunSnapshot.i(poison[4], 1), 1, 5)
	poison_stacks = clampi(RunSnapshot.i(poison[3], 1), 1, poison_stack_cap)
	poison_source = RunSnapshot.s(poison[5], "poison")
	var burn := RunSnapshot.arr(data.get("burn"), 4)
	burn_source = RunSnapshot.s(burn[3], "burn")
	burn_timer = maxf(0.0, RunSnapshot.f(burn[0], 0.0)); burn_tick_clock = RunSnapshot.f(burn[1], 0.0); burn_damage = maxi(0, RunSnapshot.i(burn[2], 0))
	freeze_timer = maxf(0.0, RunSnapshot.f(data.get("freeze"), 0.0))
	# Already counted for the weapon challenge: re-freezing must not count twice.
	_was_frozen = RunSnapshot.b(data.get("frozen_once"), false)
	shock_timer = maxf(0.0, RunSnapshot.f(data.get("shock"), 0.0))
	_shoot_clock = RunSnapshot.f(data.get("shoot"), 0.0)
	_second_shot = RunSnapshot.b(data.get("second_shot"), false)
	var charge := RunSnapshot.arr(data.get("charge"), 5)
	_charge_clock = RunSnapshot.f(charge[0], 0.0)
	_charging = RunSnapshot.b(charge[1], false)
	_charger_elapsed = RunSnapshot.f(charge[2], 0.0)
	_charger_direction = Vector2(RunSnapshot.f(charge[3], 1.0), RunSnapshot.f(charge[4], 0.0))

func apply_poison(duration: float, damage_per_tick: int, stack_cap: int = 1, source: String = "poison") -> void:
	if poison_timer <= 0.0:
		poison_stacks = 1
		poison_stack_cap = 1
	poison_timer = maxf(poison_timer, duration)
	if damage_per_tick >= poison_damage:
		poison_damage = damage_per_tick
		poison_source = source
	poison_stack_cap = maxi(poison_stack_cap, stack_cap)
	_poison_refreshed = true

func apply_burn(duration: float, damage_per_tick: int, source: String = "burn") -> void:
	burn_timer = maxf(burn_timer, duration)
	if damage_per_tick >= burn_damage:
		burn_damage = damage_per_tick
		burn_source = source

func apply_freeze(duration: float) -> void:
	if not _was_frozen:
		_was_frozen = true
		if game_ref and game_ref.has_method("note_frozen"):
			game_ref.note_frozen()
	freeze_timer = maxf(freeze_timer, duration)
	SfxPlayer.play("status/freeze_apply.wav")

func apply_shock(duration: float) -> void:
	shock_timer = maxf(shock_timer, duration)

## Returns the multiplier for an incoming hit and consumes the shock.
func consume_shock() -> float:
	if shock_timer <= 0.0:
		return 1.0
	shock_timer = 0.0
	return 1.25

func knockback(impulse: Vector2) -> void:
	if not is_boss:
		_knockback = impulse

func _physics_process(delta: float) -> void:
	if dead or not is_instance_valid(target) or GameState.screen != "playing":
		return
	hit_flash = maxf(0.0, hit_flash - delta * 7.0)
	_tick_status(delta)
	if dead:
		return
	if _tick_swipe(delta):
		velocity = Vector2.ZERO
		_check_contact(delta)
	else:
		match archetype:
			Archetype.SHOOTER:
				_process_shooter(delta)
			Archetype.CHARGER:
				_process_charger(delta)
			_:
				_process_chase(delta)
	if _knockback.length_squared() > 1.0:
		position += _knockback * delta
		_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	var draw_state := _visual_state()
	var overlay_state := _overlay_state()
	if (draw_state != _last_draw_state or overlay_state != _last_overlay_state) and _in_view():
		if draw_state != _last_draw_state:
			_last_draw_state = draw_state
			queue_redraw()
		if overlay_state != _last_overlay_state:
			_last_overlay_state = overlay_state
			_overlay.queue_redraw()

## Shadows go under every enemy and health bars over them, each on its own
## layer: besides reading better in a swarm, the engine can then draw all the
## shadows (or all the bars) in one go. Bosses draw their own.
var _overlay: Node2D
var _last_overlay_state := -1
func _add_layers() -> void:
	if is_boss:
		# Its attack warnings reach far past the sprite: never cull them.
		EmberfallShape.set_reach(self, 1000.0)
		return
	var shadow := EmberfallVfxArt.sprite_layer(self, _draw_shadow)
	shadow.filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow.z_index = -2
	_overlay = EmberfallVfxArt.sprite_layer(self, _draw_overlay)
	_overlay.filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_overlay.z_index = 1

## Everything _draw() depends on, packed in one number: it only redraws when
## this changes.
func _visual_state() -> int:
	var state := 0
	if velocity.length_squared() > 25.0:
		state = int((Time.get_ticks_msec() / 1000.0 + _walk_phase) * WALK_FPS) % WALK_CYCLE.size() + 1
	var way := _look_way()
	state = state * 3 + (0 if way.x < -5.0 else (2 if way.x > 5.0 else 1))
	state = state * 3 + VIEWS.find(_wanted_view())
	state = state * 2 + int(freeze_timer > 0.0)
	state = state * 2 + int(burn_timer > 0.0)
	return state * 8 + int(ceilf(hit_flash * 5.0))

## Same, for the health bar and the status icons.
func _overlay_state() -> int:
	var state := clampi(int(ceilf(100.0 * hp / max_hp)), 0, 100)
	state = state * 2 + int(freeze_timer > 0.0)
	state = state * 2 + int(burn_timer > 0.0)
	state = state * 2 + int(poison_timer > 0.0)
	state = state * 2 + int(shock_timer > 0.0)
	return state * 3 + VIEWS.find(_view)

## Off screen there is nothing to redraw; it catches up as it comes back in.
func _in_view() -> bool:
	if not is_instance_valid(game_ref):
		return true
	var view: Rect2 = game_ref.view_rect
	return view.size == Vector2.ZERO or view.has_point(global_position)

func _process_chase(delta: float) -> void:
	var direction := global_position.direction_to(target.global_position)
	var speed_scale := 0.35 if freeze_timer > 0.0 else 1.0
	velocity = direction * move_speed * speed_scale
	_move()
	_check_contact(delta)

func _check_contact(delta: float) -> void:
	hit_clock = maxf(0.0, hit_clock - delta)
	if global_position.distance_to(target.global_position) < CONTACT_RANGE and hit_clock <= 0.0:
		hit_clock = 1.2
		target.damage(contact_damage)

## Tirador: keeps its distance (backs off if the player gets close, closes in
## if too far) and fires at the player instead of relying only on contact.
func _process_shooter(delta: float) -> void:
	var distance := global_position.distance_to(target.global_position)
	var direction := global_position.direction_to(target.global_position)
	var speed_scale := 0.35 if freeze_timer > 0.0 else 1.0
	if distance > SHOOTER_PREFERRED_RANGE:
		velocity = direction * move_speed * speed_scale
	elif distance < SHOOTER_PREFERRED_RANGE * 0.7:
		velocity = -direction * move_speed * speed_scale * 0.6
	else:
		velocity = Vector2.ZERO
	_move()
	_check_contact(delta)
	_shoot_clock += delta
	var in_range := distance < SHOOTER_PREFERRED_RANGE * 1.3
	var shooting := _shoot_clock >= SHOOTER_FIRE_INTERVAL - SHOOTER_TURN or _shoot_clock <= SHOOTER_HOLD + (HeroicCatalog.SECOND_SHOT_DELAY if _is_heroic() else 0.0)
	_aim_way = direction if in_range and shooting else Vector2.ZERO
	if _shoot_clock >= SHOOTER_FIRE_INTERVAL and in_range:
		_shoot_clock = 0.0
		_fire_at_player()
		_second_shot = _is_heroic()
	elif _second_shot and _shoot_clock >= HeroicCatalog.SECOND_SHOT_DELAY:
		_second_shot = false
		_fire_at_player()

func _is_heroic() -> bool:
	return HeroicCatalog.is_heroic(GameState.current_stage_context)

func _fire_at_player() -> void:
	if not is_instance_valid(game_ref):
		return
	var proj := EmberfallBossProjectile.new()
	proj.global_position = global_position
	proj.direction = global_position.direction_to(target.global_position)
	proj.speed = SHOOTER_PROJECTILE_SPEED
	proj.damage_amount = contact_damage * 2
	proj.target = target
	game_ref.add_child(proj)

## Cargador: chases normally, then periodically commits to a short, fast
## dash — telegraphed only by its own approach speed picking up, not a full
## boss-style warning (it's a rank-and-file enemy, not a boss encounter).
func _process_charger(delta: float) -> void:
	if _charging:
		velocity = _charger_direction * move_speed * CHARGER_SPEED_MULT
		_move()
		_check_contact(delta)
		_charger_elapsed += delta
		if _charger_elapsed >= CHARGER_DURATION:
			_charging = false
			_charge_clock = 0.0
		return
	var direction := global_position.direction_to(target.global_position)
	var speed_scale := 0.35 if freeze_timer > 0.0 else 1.0
	velocity = direction * move_speed * speed_scale
	_move()
	_check_contact(delta)
	_charge_clock += delta
	if _charge_clock >= CHARGER_INTERVAL:
		_charging = true
		_charger_elapsed = 0.0
		_charger_direction = global_position.direction_to(target.global_position)

func _tick_status(delta: float) -> void:
	freeze_timer = maxf(0.0, freeze_timer - delta)
	shock_timer = maxf(0.0, shock_timer - delta)
	if poison_timer > 0.0:
		poison_timer -= delta
		poison_tick_clock -= delta
		if poison_tick_clock <= 0.0:
			poison_tick_clock = 1.0
			_status_damage(poison_damage * poison_stacks, "poison", "status/poison_tick.wav", poison_source)
			if _poison_refreshed and poison_stacks < poison_stack_cap:
				poison_stacks += 1
			_poison_refreshed = false
	if burn_timer > 0.0:
		burn_timer -= delta
		burn_tick_clock -= delta
		if burn_tick_clock <= 0.0:
			burn_tick_clock = 1.0
			_status_damage(burn_damage, "fire", "status/burn_tick.wav", burn_source)

## Damage from poison/burn ticks bypasses combat multipliers (crit, boost_damage)
## since it's a flat damage-over-time effect, but still grants kill rewards.
## Only the permanent upgrade of its element raises it; ticks are so small
## that the fraction is paid by chance instead of being rounded away.
func _status_damage(amount: int, element: String, sfx: String, source: String) -> void:
	SfxPlayer.play(sfx)
	if is_instance_valid(game_ref) and game_ref.has_method("element_multiplier"):
		amount = int(floorf(amount * game_ref.element_multiplier(element) + randf()))
	if is_instance_valid(game_ref) and game_ref.has_method("spawn_damage_number"):
		game_ref.spawn_damage_number(global_position, amount, false)
	if is_instance_valid(game_ref) and game_ref.has_method("record_damage"):
		game_ref.record_damage(source, mini(amount, hp))
	if damage(amount) and is_instance_valid(game_ref) and game_ref.has_method("_on_enemy_killed"):
		game_ref._on_enemy_killed(self)

func damage(amount: int) -> bool:
	if dead:
		return false
	hp -= amount
	hit_flash = 0.7
	if hp <= 0:
		dead = true
		queue_free()
		return true
	return false

static var _shared_texture: Texture2D

func _init() -> void:
	# The walk art is big and drawn small: smooth it so it doesn't shimmer.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## Walk frames per archetype and chapter: assets/enemigos/<type>/cap<N>/
## walk_00..02.png (cropped to the character, so they align by the feet).
## A chapter missing its art borrows another chapter's; no art at all falls
## back to the shared tinted sprite.
const ENEMY_ART_DIR := "res://assets/personajes/enemigos/"
const ARCHETYPE_FOLDERS := {
	Archetype.CHASER: "chaser", Archetype.FAST: "fast", Archetype.TANK: "tank",
	Archetype.SHOOTER: "shooter", Archetype.CHARGER: "charger",
}
## Which way the art faces (-1 left, 1 right, 0 front): it is flipped when the
## enemy walks the other way. All the classic art looks right.
const CLASSIC_FACING := 1
const WALK_FPS := 7.0
const WALK_CYCLE := [0, 1, 2, 1]
## Mini-bosses of chapters 1-3 walk with their chapter boss's frames, which
## look right.
const MINIBOSS_WALKS: Array[String] = [
	"res://assets/personajes/jefes/01_coloso_runico/",
	"res://assets/personajes/jefes/02_guardian_hueco/",
	"res://assets/personajes/jefes/03_matriarca_ceniza/",
]
## How far down each of those pictures the feet are (0 top, 1 bottom).
const MINIBOSS_FEET: Array[float] = [0.875, 0.955, 0.955]
static var _walk_cache := {}
static var _art_cache := {}
var _walk_phase := randf() * 10.0
var _face_left := false
## Chapter rosters have a side view and a front view: "front" while walking
## mostly down, "side" otherwise. Nobody has a back view, and walking up with
## the front one looks like walking backwards.
var _view := "side"
var _last_draw_state := -1

static func walk_frames(folder: String, chapter: int) -> Array:
	return walk_art(folder, chapter)["side"]

## A chapter's art for an archetype folder ("chaser" ... "elite"):
##   {side: [3 frames], front and back: [3 frames, or empty], facing: -1/0/1, pixel: bool}
## With a ChapterCatalog roster: <roster>/side_right/, <roster>/front/ and
## <roster>/back/ walk_00..02.png, all on one canvas with the feet on the same
## row. The classic art is enemigos/<type>/cap<N>/walk_00..02.png (cropped to
## the character, so they align by the feet), with front/ and back/ inside;
## a view without art shows the side one. A chapter missing it all borrows
## another chapter's. No art at all ("side" empty) falls back to the shared
## tinted sprite.
static func walk_art(folder: String, chapter: int) -> Dictionary:
	var key := "%s/%d" % [folder, chapter]
	if _art_cache.has(key):
		return _art_cache[key]
	var art := {"side": [], "front": [], "back": [], "facing": CLASSIC_FACING, "pixel": false}
	var roster := ChapterCatalog.roster_folder(chapter, folder)
	if roster != "":
		art["side"] = _load_walk(roster + "side_right/")
		art["front"] = _load_walk(roster + "front/")
		art["back"] = _load_walk(roster + "back/")
		art["facing"] = 1
		art["pixel"] = ChapterCatalog.is_pixel_art(chapter)
	if (art["side"] as Array).is_empty():
		art["front"] = []
		art["back"] = []
		art["facing"] = CLASSIC_FACING
		art["pixel"] = false
		for cap in [chapter, 1, 2, 3]:
			var base := "%s%s/cap%d/" % [ENEMY_ART_DIR, folder, cap]
			var frames := _load_walk(base)
			if not frames.is_empty():
				art["side"] = frames
				art["front"] = _load_walk(base + "front/")
				art["back"] = _load_walk(base + "back/")
				break
	for view in VIEWS:
		if (art[view] as Array).size() < 3:
			art[view] = [] if view != "side" else art[view]
		art[view + "_size"] = _biggest_side(art[view])
		art[view + "_top"] = _empty_top(art[view])
	_art_cache[key] = art
	return art

## Every art folder of a chapter, as walk_art() and the mini-boss use them.
const ART_FOLDERS: Array[String] = ["chaser", "fast", "tank", "shooter", "charger", "elite"]

## Files a run in `chapter` will draw its enemies with, for the loading screen.
static func chapter_art_paths(chapter: int) -> Array[String]:
	var bases: Array[String] = [MINIBOSS_WALKS[clampi(chapter, 1, MINIBOSS_WALKS.size()) - 1]]
	for folder in ART_FOLDERS:
		var roster := ChapterCatalog.roster_folder(chapter, folder)
		if roster != "" and ResourceLoader.exists(roster + "side_right/walk_00.png"):
			bases.append(roster + "side_right/")
			bases.append(roster + "front/")
			bases.append(roster + "back/")
			continue
		for cap in [chapter, 1, 2, 3]:
			var base := "%s%s/cap%d/" % [ENEMY_ART_DIR, folder, cap]
			if ResourceLoader.exists(base + "walk_00.png"):
				bases.append_array([base, base + "front/", base + "back/"])
				break
	var paths: Array[String] = []
	for base in bases:
		for i in 3:
			var path := base + "walk_%02d.png" % i
			if path not in paths and ResourceLoader.exists(path):
				paths.append(path)
	return paths

static func has_walk_art(folder: String, chapter: int) -> bool:
	return _art_cache.has("%s/%d" % [folder, chapter])

static func _biggest_side(frames: Array) -> float:
	var biggest := 1.0
	for f: Texture2D in frames:
		biggest = maxf(biggest, maxf(f.get_width(), f.get_height()))
	return biggest

## Empty rows above the tallest of `frames`, so the health bar sits on the head.
static func _empty_top(frames: Array) -> float:
	var top := INF
	for f: Texture2D in frames:
		var image := f.get_image()
		top = minf(top, float(image.get_used_rect().position.y) if image else 0.0)
	return top if top < INF else 0.0

static func _load_walk(base: String) -> Array:
	if _walk_cache.has(base):
		return _walk_cache[base]
	var frames: Array = []
	if ResourceLoader.exists(base + "walk_00.png"):
		for i in 3:
			var path := base + "walk_%02d.png" % i
			if ResourceLoader.exists(path):
				frames.append(load(path))
	_walk_cache[base] = frames
	return frames

func _chapter() -> int:
	return int(GameState.current_stage_context.get("chapter", 1))

## This enemy's art, looked up again only if what decides it changes.
var _art := {}
var _art_key := -1
func _own_art() -> Dictionary:
	var chapter := _chapter()
	var key := chapter * 100 + archetype * 2 + int(elite_tier > 0)
	if key != _art_key:
		_art_key = key
		_art = walk_art(_art_folder(), chapter)
	return _art

## The frames on screen now (side or front view); empty for bosses and
## enemies with no art of their own.
func _current_frames() -> Array:
	if is_boss:
		return []
	return _own_art()[_shown_view()]

## The view on screen: `_view`, or the side while that one has no art.
func _shown_view() -> String:
	return "side" if (_own_art()[_view] as Array).is_empty() else _view

func _current_facing() -> int:
	if is_boss:
		return 0
	return int(_own_art()["facing"]) if _shown_view() == "side" else 0

## What the enemy looks like right now (for the death effect).
func death_texture() -> Texture2D:
	var frames := _current_frames()
	if not frames.is_empty():
		return frames[0]
	if _shared_texture == null:
		_shared_texture = load("res://assets/personajes/enemigos/generico.png") as Texture2D
	return _shared_texture

func uses_own_art() -> bool:
	return not _current_frames().is_empty()

func faces_left() -> bool:
	return _needs_flip(_current_facing())

func _needs_flip(facing: int) -> bool:
	return facing != 0 and ((_face_left and facing > 0) or (not _face_left and facing < 0))

func _art_folder() -> String:
	return "elite" if elite_tier > 0 else str(ARCHETYPE_FOLDERS.get(archetype, "chaser"))

## Archetypes share the one enemy sprite (no new art) — a distinct tint and
## size per type is enough to read as a different threat at a glance.
const ARCHETYPE_TINTS := {
	Archetype.CHASER: Color(1.0, 1.0, 1.0),
	Archetype.FAST: Color(0.72, 0.92, 0.58),
	Archetype.TANK: Color(0.86, 0.79, 0.54),
	Archetype.SHOOTER: Color(0.62, 0.78, 0.92),
	Archetype.CHARGER: Color(1.25, 0.48, 0.34),
}
const ARCHETYPE_SIZES := {
	Archetype.CHASER: 60.0,
	Archetype.FAST: 52.0,
	Archetype.TANK: 74.0,
	Archetype.SHOOTER: 56.0,
	Archetype.CHARGER: 62.0,
}

## Overridden by EmberfallBoss so its 3 campaign variants read as visually
## distinct even though they share this one sprite/draw path.
func _boss_tint() -> Color:
	return Color(1.4, 0.7, 0.7)


## On-screen size, also used by the death effect.
func visual_size() -> float:
	var size := 100.0 if is_boss else float(ARCHETYPE_SIZES.get(archetype, 60.0))
	if elite_tier > 0:
		size *= 1.8 if elite_tier >= 2 else 1.4
	return size

func visual_tint() -> Color:
	if is_boss:
		return _boss_tint()
	return ARCHETYPE_TINTS.get(archetype, Color.WHITE)

## Ground shadow, plus the golden or violet ring of élites and mini-bosses.
## Never changes, so it is drawn once.
func _draw_shadow(canvas: CanvasItem) -> void:
	var size := visual_size()
	if elite_tier > 0:
		var aura := Color("e8b84a") if elite_tier == 1 else Color("b07cff")
		EmberfallShape.disc(canvas, Vector2.ZERO, size * 0.55, Color(aura, 0.16))
		EmberfallShape.arc(canvas, Vector2.ZERO, size * 0.55, 0.0, TAU, Color(aura, 0.7), 2.5)
	EmberfallShape.oval(canvas, Vector2(0, size * 0.42), Vector2(size * 0.36, size * 0.126), Color(0, 0, 0, 0.28))

## Health bar and status icons.
func _draw_overlay(canvas: CanvasItem) -> void:
	var top := _sprite_top()
	var bar_width := 70.0 if elite_tier > 0 else 50.0
	EmberfallShape.rect(canvas, Rect2(-bar_width / 2, top - 9, bar_width, 4), Color(0.04, 0.08, 0.10, 0.85))
	EmberfallShape.rect(canvas, Rect2(-bar_width / 2, top - 9, bar_width * clampf(float(hp) / float(max_hp), 0.0, 1.0), 4), Color(0.95, 0.68, 0.25) if elite_tier > 0 else Color(0.91, 0.30, 0.29))
	draw_status_icons(Vector2(0, top - 19), canvas)

## Mini-bosses wear their chapter boss's pose, except in chapters with a
## roster of their own: there they are the roster's élite, bigger.
func _wears_boss_pose() -> bool:
	return elite_tier >= 2 and (ChapterCatalog.roster_folder(_chapter(), "elite") == "" or _current_frames().is_empty())

## Of visual_size(): bigger than any élite, a bit smaller than a boss.
const BOSS_POSE_SCALE := 1.05

## Top edge of the sprite on screen; the health bar sits right above it.
func _sprite_top() -> float:
	var size := visual_size()
	if _wears_boss_pose():
		return _miniboss_top(size)
	var frames := _current_frames()
	if frames.is_empty():
		return -size / 2.0
	var empty: float = _own_art()[_shown_view() + "_top"]
	return size * 0.45 - (_tallest() - empty) * _walk_scale(size)

func _miniboss_top(size: float) -> float:
	return size * (0.45 - BOSS_POSE_SCALE * MINIBOSS_FEET[clampi(_chapter(), 1, MINIBOSS_FEET.size()) - 1])

func _draw() -> void:
	var size := visual_size()
	_update_view()
	var frames := _current_frames()
	if _wears_boss_pose():
		var walk := _load_walk(MINIBOSS_WALKS[clampi(_chapter(), 1, MINIBOSS_WALKS.size()) - 1])
		var boss_size := size * BOSS_POSE_SCALE
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if _needs_flip(1) else 1.0, 1.0))
		draw_texture_rect(walk[_walk_index(WALK_FPS)], Rect2(-boss_size / 2.0, _miniboss_top(size), boss_size, boss_size), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if not frames.is_empty():
		_draw_walk(frames, size)
		return
	if _shared_texture == null:
		_shared_texture = load("res://assets/personajes/enemigos/generico.png") as Texture2D
	var tint := visual_tint()
	if freeze_timer > 0.0:
		tint = tint * Color(0.7, 0.9, 1.3)
	elif burn_timer > 0.0:
		tint = tint * Color(1.2, 0.85, 0.7)
	# Values above 1 brighten the sprite: a real white flash on hit.
	var flash := hit_flash * (0.6 if GameState.reduce_motion else 2.5)
	tint = Color(tint.r + flash, tint.g + flash, tint.b + flash, tint.a)
	draw_texture_rect(_shared_texture, Rect2(-size / 2, -size / 2, size, size), false, tint)

const VIEWS: Array[String] = ["side", "front", "back"]

## Which view and side the enemy shows, from where it looks.
func _update_view() -> void:
	_view = _wanted_view()
	var way := _look_way()
	if absf(way.x) > 5.0:
		_face_left = way.x < 0.0

## Where it aims while shooting, else the way it walks.
func _look_way() -> Vector2:
	return _aim_way * 100.0 if _aim_way != Vector2.ZERO else velocity

func _wanted_view() -> String:
	var way := _look_way()
	if absf(way.x) < 5.0 and absf(way.y) < 5.0:
		return _view
	return CharacterAnimations.view_towards(way, _view)

## Longest side among the frames on screen now.
func _tallest() -> float:
	return _own_art()[_shown_view() + "_size"]

## Which of the three walk frames goes now; the first one when standing.
func _walk_index(fps: float) -> int:
	if velocity.length() <= 5.0:
		return 0
	return WALK_CYCLE[int((Time.get_ticks_msec() / 1000.0 + _walk_phase) * fps) % WALK_CYCLE.size()]

func _walk_scale(size: float) -> float:
	return size * 1.15 / _tallest()

## Own art: one scale for all frames (from the biggest), bottom-aligned at
## the shadow so the walk cycle doesn't bob in size or slide.
func _draw_walk(frames: Array, size: float) -> void:
	var art := _own_art()
	var k := _walk_scale(size)
	# Small pixel-art rosters are scaled up: keep their pixels sharp.
	var wanted_filter := CanvasItem.TEXTURE_FILTER_NEAREST if art["pixel"] else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if texture_filter != wanted_filter:
		texture_filter = wanted_filter
	var tex: Texture2D = frames[mini(_walk_index(WALK_FPS), frames.size() - 1)]
	var flip := faces_left()
	var drawn := tex.get_size() * k
	var tint := Color.WHITE
	if freeze_timer > 0.0:
		tint = Color(0.7, 0.9, 1.3)
	elif burn_timer > 0.0:
		tint = Color(1.2, 0.85, 0.7)
	var flash := hit_flash * (0.6 if GameState.reduce_motion else 2.5)
	tint = Color(tint.r + flash, tint.g + flash, tint.b + flash)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-drawn.x / 2.0, size * 0.45 - drawn.y, drawn.x, drawn.y), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Small glyphs above the health bar, one per active status, so the player
## can read at a glance what their build is doing to each enemy.
func draw_status_icons(center: Vector2, canvas: CanvasItem = self) -> void:
	if burn_timer <= 0.0 and poison_timer <= 0.0 and freeze_timer <= 0.0 and shock_timer <= 0.0:
		return
	var active: Array[String] = []
	if burn_timer > 0.0: active.append("burn")
	if poison_timer > 0.0: active.append("poison")
	if freeze_timer > 0.0: active.append("freeze")
	if shock_timer > 0.0: active.append("shock")
	var spacing := 15.0
	var x := -spacing * (active.size() - 1) / 2.0
	for status in active:
		var c := center + Vector2(x, 0)
		x += spacing
		# Badge art for burn/poison/freeze (assets/vfx/estados); shock and any
		# missing badge keep the small drawn glyph.
		if EmberfallShape.badge(canvas, status, c, 14.0):
			continue
		EmberfallShape.disc(canvas, c, 6.5, Color(0.05, 0.03, 0.10, 0.75))
		match status:
			"burn":
				EmberfallShape.rhombus(canvas, c, Vector2(0, -5), Vector2(3.5, 0), Color("ff9a3c"))
				EmberfallShape.disc(canvas, c + Vector2(0, 2), 2.0, Color("ffd36a"))
			"poison":
				EmberfallShape.disc(canvas, c + Vector2(0, 1.5), 3.5, Color("5ad65a"))
				EmberfallShape.rhombus(canvas, c, Vector2(0, -5.5), Vector2(3, 0), Color("5ad65a"))
			"freeze":
				for i in 3:
					var d := Vector2.from_angle(PI / 3.0 * i) * 5.0
					EmberfallShape.ray(canvas, c - d, c + d, Color("aee6ff"), 1.5)
			"shock":
				for i in SHOCK_BOLT.size() - 1:
					EmberfallShape.ray(canvas, c + SHOCK_BOLT[i], c + SHOCK_BOLT[i + 1], Color("7ff5ea"), 1.8)

const SHOCK_BOLT: Array[Vector2] = [Vector2(-2, -5), Vector2(2, -1), Vector2(-2, 1), Vector2(2, 5)]
