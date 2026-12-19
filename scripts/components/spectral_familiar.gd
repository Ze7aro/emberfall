extends Node2D
class_name EmberfallSpectralFamiliar

const SkillProjectileScript := preload("res://scripts/components/skill_projectile.gd")

## Familiar Espectral: floats around the player at its own slot on a slow
## circle and shoots a bolt at the nearest enemy in range on its own clock.
## game_world owns the stats and re-syncs them on every level/evolution.

const RANGE := 300.0
const ORBIT_RADIUS := 62.0

var game_ref: Node
var player_node: Node2D
var slot := 0
var slot_count := 1
var damage := 10
var fire_interval := 1.2
## Enemies each shot goes through (level 2 on).
var pierce := 0
var _clock := 0.0
var _time := 0.0
var _shot_flash := 0.0
## Legión Espectral: gold halo and eyes.
var evolved := false
const FAMILIAR_HEIGHT := 44.0
## It turns to face the enemy it attacks (the art looks to the right). It
## keeps an eye on the nearest one so it already faces it when it shoots.
const LOOK_INTERVAL := 0.15
const TURN_SPEED := 14.0
var _look_clock := 0.0
var _look_angle := 0.0
var _target: Node2D

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing" or not is_instance_valid(player_node):
		return
	_time += delta
	_shot_flash = move_toward(_shot_flash, 0.0, delta * 5.0)
	var angle := _time * 1.2 + TAU * float(slot) / float(maxi(1, slot_count))
	var goal := player_node.global_position + Vector2(cos(angle), sin(angle) * 0.6) * ORBIT_RADIUS + Vector2(0, -18)
	global_position = global_position.lerp(goal, minf(1.0, delta * 8.0))
	_look_clock -= delta
	if _look_clock <= 0.0:
		_look_clock = LOOK_INTERVAL
		_target = game_ref.nearest_from(game_ref.enemies, global_position, RANGE)
	_turn(delta)
	_clock += delta
	if _clock >= fire_interval:
		var target: EmberfallEnemy = game_ref.nearest_from(game_ref.enemies, global_position, RANGE)
		if target:
			_clock = 0.0
			_fire(target)
	queue_redraw()

## Toward the target; with nobody in range it levels out on the side it was
## already facing.
func _turn(delta: float) -> void:
	var wanted := PI if cos(_look_angle) < 0.0 else 0.0
	if is_instance_valid(_target):
		wanted = global_position.angle_to_point(_target.global_position)
	_look_angle = lerp_angle(_look_angle, wanted, minf(1.0, delta * TURN_SPEED))

func _fire(target: EmberfallEnemy) -> void:
	_shot_flash = 1.0
	_target = target
	var bolt := SkillProjectileScript.new()
	bolt.game_ref = game_ref
	bolt.style = SkillProjectileScript.Style.BOLT
	bolt.color = Color("8ff0d0")
	bolt.global_position = global_position
	bolt.direction = global_position.direction_to(target.global_position)
	bolt.speed = 420.0 * game_ref.proj_speed_multiplier()
	bolt.damage = damage
	bolt.lifetime = 0.9
	bolt.pierce = pierce
	bolt.source_id = "familiar"
	bolt.evolved = game_ref.is_evolved("familiar")
	game_ref.add_child(bolt)

## Small hooded ghost: round head, a body that narrows into a wavy tail,
## glowing eyes. Not additive (it's a creature, not light), only its halo.
func _draw() -> void:
	var bob := sin(_time * 5.0) * 2.0
	var art := EmberfallVfxArt.frames("familiar")
	if not art.is_empty():
		# Sprite art (assets/vfx/familiar), looping 0-1-2-1 with the bob.
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		EmberfallFx.glow(self, Vector2(0, bob - 8.0), 22.0, EmberfallFx.GOLD if evolved else Color("8ff0d0"), 0.26 if evolved else 0.2)
		var cycle := [0, 1, 2, 1]
		var tex: Texture2D = art[mini(cycle[int(_time * 6.0) % cycle.size()], art.size() - 1)]
		var k := FAMILIAR_HEIGHT / float(tex.get_height())
		var drawn := tex.get_size() * k
		# Mirrored when it looks left, so it never flies upside down.
		draw_set_transform(Vector2(0, bob + 10.0 - FAMILIAR_HEIGHT * 0.5), _look_angle, Vector2(1.0, -1.0 if cos(_look_angle) < 0.0 else 1.0))
		draw_texture_rect(tex, Rect2(-drawn * 0.5, drawn), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _shot_flash > 0.0:
			for spark in 4:
				var at := Vector2.RIGHT.rotated(TAU * float(spark) / 4.0 + _time * 2.0) * (12.0 + 5.0 * (1.0 - _shot_flash))
				draw_rect(Rect2(at + Vector2(0, bob) - Vector2.ONE * 2.0, Vector2(4.0, 4.0)), Color(1, 1, 1, _shot_flash))
		return
	var body := Color(0.80, 0.95, 0.92, 0.85)
	var eye := EmberfallFx.GOLD if evolved else Color("2de1d0")
	EmberfallFx.glow(self, Vector2(0, bob), 16.0, EmberfallFx.GOLD if evolved else Color("8ff0d0"), 0.35)
	var outline := PackedVector2Array()
	# Head arc on top, then down the sides into a 3-point wavy tail.
	for i in 9:
		var a := PI + PI * float(i) / 8.0
		outline.append(Vector2(cos(a) * 7.0, bob - 2.0 + sin(a) * 7.0))
	var wave := sin(_time * 8.0) * 1.5
	outline.append(Vector2(7.0, bob + 6.0))
	outline.append(Vector2(4.5 + wave, bob + 10.0))
	outline.append(Vector2(2.0, bob + 7.0))
	outline.append(Vector2(0.0 - wave, bob + 11.0))
	outline.append(Vector2(-2.0, bob + 7.0))
	outline.append(Vector2(-4.5 + wave, bob + 10.0))
	outline.append(Vector2(-7.0, bob + 6.0))
	draw_colored_polygon(outline, body)
	outline.append(outline[0])
	draw_polyline(outline, Color("2b4f57"), 1.2)
	EmberfallShape.disc(self, Vector2(-2.6, bob - 2.0), 1.6, eye)
	EmberfallShape.disc(self, Vector2(2.6, bob - 2.0), 1.6, eye)
	EmberfallShape.disc(self, Vector2(-2.6, bob - 2.4), 0.6, Color.WHITE)
	EmberfallShape.disc(self, Vector2(2.6, bob - 2.4), 0.6, Color.WHITE)
	if _shot_flash > 0.0:
		draw_rect(Rect2(Vector2(-2.0, bob - 14.0), Vector2(4.0, 4.0)), Color(1, 1, 1, _shot_flash))
