extends CharacterBody2D
class_name EmberfallPlayer

## Where the hero stands, relative to the body center (the node's origin).
const FEET_OFFSET := Vector2(0, 19)

signal died
const BASE_MAX_HP := 10 # 5 hearts, 2 half-heart units each
const DEFAULT_SPRITE_FOLDER := "variante_01_baculo (Vaelor)"
const SPRITE_SCALE := 0.38 # 256px source frames down to ~97px on screen
const BASE_ATTACK_INTERVAL := 1.2 # seconds between weapon attacks; game_world scales it (Enfriamiento, hero, weapon level)

var hp := BASE_MAX_HP
var max_hp := BASE_MAX_HP
var speed := 220.0
var invulnerable := 0.0
var game: Node
var touch_direction := Vector2.ZERO
var _regen_accum := 0.0
var _sprite: AnimatedSprite2D
var _facing_right := true
var _attack_anim_time := 0.0
var _attack_length := CharacterAnimations.ATTACK_TIME
## Side of the enemy being attacked (-1, 1), or 0 to face the way it walks.
var _attack_side := 0
var _camera: Camera2D
var _hit_shake_time := 0.0
var _hit_shake_strength := 3.0

## Continuous aim direction, not just the 2-way body-sprite facing: updated
## whenever the player actually moves, and read as a fallback by anything
## that wants "the direction the player is oriented" when there's no live
## target to aim at (the basic attack itself always has one, since it only
## fires when an enemy exists — see game_world._fire_weapon).
var facing_direction := Vector2.RIGHT

## Where shots/effects originate — a fixed offset toward the front of the
## character, not the body center/feet. Kept as a real child node (not just
## a computed offset) so it's easy to see/adjust in the editor later.
var projectile_origin: Marker2D

func setup(owner: Node) -> void:
	game = owner
	# Collides only with solid decor (layer 1); a small circle at the feet so
	# the hero can squeeze past props without snagging.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var feet := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	feet.shape = circle
	feet.position = FEET_OFFSET
	add_child(feet)
	var hero_data := GameState.get_character_data(GameState.selected_character_id)
	max_hp += GameState.get_equipped_bonus("health")
	if hero_data != null:
		max_hp = maxi(2, max_hp + hero_data.hp_modifier)
	hp = max_hp
	speed *= 1.0 + GameState.permanent_speed * 0.05 + GameState.equipment_stat("speed") / 100.0
	if hero_data != null:
		speed *= hero_data.move_speed_modifier
	_camera = Camera2D.new()
	_camera.zoom = Vector2(0.8, 0.8)
	_camera.position_smoothing_enabled = true
	_camera.enabled = true
	add_child(_camera)

	var folder := GameState.selected_character_sprite_folder if GameState.selected_character_sprite_folder != "" else DEFAULT_SPRITE_FOLDER
	_sprite = AnimatedSprite2D.new()
	var melee := hero_data != null and hero_data.is_melee()
	var paired := hero_data != null and hero_data.paired
	_sprite.sprite_frames = CharacterAnimations.build_sprite_frames(folder, melee, paired)
	if melee:
		_attack_length = CharacterAnimations.MELEE_TIME
	elif paired:
		_attack_length = CharacterAnimations.GUN_TIME
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	add_child(_sprite)
	_sprite.play("idle_right")

	projectile_origin = Marker2D.new()
	projectile_origin.name = "ProjectileOrigin"
	projectile_origin.position = Vector2(19, -15) # slightly forward/up from center, not the feet
	add_child(projectile_origin)
	queue_redraw()

## RUN-RESUME: health, stats rolled at setup() and position. Called after
## setup() on restore, so the saved max_hp (Vitalidad picks included) and
## speed win over whatever the current upgrades/equipment would give.
func to_snapshot() -> Dictionary:
	return {"pos": [global_position.x, global_position.y], "hp": hp, "max_hp": max_hp, "speed": speed,
		"invulnerable": invulnerable, "regen": _regen_accum, "facing": [facing_direction.x, facing_direction.y]}

func apply_snapshot(data: Dictionary) -> void:
	position = RunSnapshot.v2(data.get("pos"), position)
	max_hp = maxi(1, RunSnapshot.i(data.get("max_hp"), max_hp))
	hp = clampi(RunSnapshot.i(data.get("hp"), max_hp), 1, max_hp)
	speed = maxf(1.0, RunSnapshot.f(data.get("speed"), speed))
	invulnerable = clampf(RunSnapshot.f(data.get("invulnerable"), 0.0), 0.0, 5.0)
	_regen_accum = clampf(RunSnapshot.f(data.get("regen"), 0.0), 0.0, 1.0)
	var facing := RunSnapshot.v2(data.get("facing"), Vector2.RIGHT)
	facing_direction = facing.normalized() if facing.length_squared() > 0.01 else Vector2.RIGHT
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not game or GameState.screen != "playing":
		return
	var input := touch_direction if touch_direction.length_squared() > 0.01 else Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if input.length_squared() > 0.01:
		facing_direction = input.normalized()
	velocity = input * speed * game.speed_multiplier()
	move_and_slide()
	invulnerable = maxf(0.0, invulnerable - delta)
	_update_hit_shake(delta)
	_tick_regen(delta)
	_update_animation(input, delta)
	queue_redraw()

## Walk while moving, idle on the last frame faced otherwise; an attack in
## progress takes priority over both until its short duration elapses.
func _update_animation(input: Vector2, delta: float) -> void:
	if absf(input.x) > 0.05:
		_facing_right = input.x > 0.0
		projectile_origin.position.x = absf(projectile_origin.position.x) * (1.0 if _facing_right else -1.0)
	if _attack_anim_time > 0.0:
		_sprite.flip_h = _attack_faces_left()
		_attack_anim_time = maxf(0.0, _attack_anim_time - delta)
		return
	_sprite.flip_h = false
	var moving := input.length_squared() > 0.01
	var target := ("walk_right" if _facing_right else "walk_left") if moving else ("idle_right" if _facing_right else "idle_left")
	if _sprite.animation != target:
		_sprite.play(target)

## Called by game_world when the hero's own weapon fires. The attack art only
## faces right: it is mirrored when the enemy (`aim`) is to the left, or while
## the hero faces left if there is no aim. `second_hand` uses the other arm.
func play_attack(aim := Vector2.ZERO, second_hand := false) -> void:
	_attack_anim_time = _attack_length
	_attack_side = int(signf(aim.x))
	_sprite.flip_h = _attack_faces_left()
	_sprite.stop()
	_sprite.play("attack_b" if second_hand and _sprite.sprite_frames.has_animation("attack_b") else "attack")

func _attack_faces_left() -> bool:
	return _attack_side < 0 if _attack_side != 0 else not _facing_right

## Tip of each gun in Cinder's attack art, on the side it aims at.
func gun_position(aim: Vector2, second_gun: bool) -> Vector2:
	var tip := Vector2(28, -8) if second_gun else Vector2(38, -13)
	return global_position + Vector2(-tip.x if aim.x < 0.0 else tip.x, tip.y)

func _tick_regen(delta: float) -> void:
	var rate: float = game.regen_per_second()
	if rate <= 0.0 or hp >= max_hp:
		return
	_regen_accum += rate * delta
	var whole := int(_regen_accum)
	if whole > 0:
		_regen_accum -= whole
		hp = mini(max_hp, hp + whole)
		queue_redraw()

func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	queue_redraw()

func damage(amount: int) -> void:
	if invulnerable > 0.0 or GameState.screen != "playing":
		return
	# Armadura / Égida Rúnica: a blocked hit still grants a short grace
	# window so one swarm can't strip every charge in the same instant.
	if game and game.try_block():
		invulnerable = 0.6
		return
	if game:
		amount = game.incoming_damage(amount)
	invulnerable = 1.2 + (game.invuln_bonus() if game else 0.0)
	_hit_shake_time = 0.0 if GameState.reduce_motion else 0.10
	_hit_shake_strength = 3.0
	GameState.vibrate(60)
	if game:
		game.note_damage_taken(mini(amount, hp))
	hp = maxi(0, hp - amount)
	SfxPlayer.play("combat/player_hit.wav")
	if hp == 0:
		died.emit()
	queue_redraw()

## A stronger, longer shake for big moments (a boss landing). Off with
## "Menos movimiento".
func shake(time: float, strength: float) -> void:
	if GameState.reduce_motion:
		return
	_hit_shake_time = maxf(_hit_shake_time, time)
	_hit_shake_strength = maxf(strength, 1.0)

## Keeps the camera over a closed map (daily-dungeon arenas).
func set_camera_bounds(bounds: Rect2) -> void:
	if not is_instance_valid(_camera):
		return
	_camera.limit_left = int(bounds.position.x)
	_camera.limit_top = int(bounds.position.y)
	_camera.limit_right = int(bounds.end.x)
	_camera.limit_bottom = int(bounds.end.y)

## A 3px, 0.1s nudge confirms that the hero was hit without the prolonged
## camera shake that becomes tiring in a top-down mobile survival game.
func _update_hit_shake(delta: float) -> void:
	if not is_instance_valid(_camera):
		return
	_hit_shake_time = maxf(0.0, _hit_shake_time - delta)
	if _hit_shake_time > 0.0:
		_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _hit_shake_strength
	else:
		_camera.offset = Vector2.ZERO

