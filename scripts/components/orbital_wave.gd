extends Node2D
class_name EmberfallOrbitalWave

## Onda Orbital v2: 2-6 glowing moons continuously orbiting the player in an
## ellipse (radius_x > radius_y, matching the game's 3/4 perspective), each
## one damaging whatever it touches on its own per-target cooldown — replacing
## the old model of a single flat-radius pulse hitting everything at once.
## See assets/emberfall_habilidades_sprites/onda_orbital_v2/README.md and
## PROMPT_IMPLEMENTACION_GODOT.md for the source design brief. One deliberate
## departure from that brief: moons are plain Node2D visuals hit-tested by
## simple distance checks here, not Area2D/CollisionShape2D pairs — every
## other ability in this project (orbital's old model, area, chain, fire,
## blizzard) already damages this same way, so this reuses that instead of
## introducing a second, physics-collision-based hit path alongside it.

const MOON_SCRIPT := preload("res://scripts/components/orbital_moon.gd")
const MIN_MOONS := 2
const MAX_MOONS := 6
const RADIUS_X := 96.0
const RADIUS_Y := 56.0
const ANGULAR_SPEED := 2.4 # radians/sec
const HIT_DISTANCE := 38.0 # moon radius + a typical enemy's half-size
const HIT_COOLDOWN := 0.6 # seconds of simulated time, see _check_hits
## Eclipse Eterno's second layer: as many moons again on a wider orbit,
## turning the other way, offset half a slot so the two layers interleave.
const OUTER_SCALE := 1.6
const OUTER_SPEED := 0.8 # × ANGULAR_SPEED, in the opposite direction

var game_ref: Node
## Moons are parented here (not to this node) so their draw order can be
## reordered directly against the player's own sprite every frame — see the
## z-order note in _physics_process for why that's needed instead of z_index.
var player_node: Node2D
var damage := 10
## Scales the orbit with the Área passive.
var radius_scale := 1.0
## Eclipse Eterno: each hit also pushes the enemy outward.
var knockback_force := 0.0
var moon_count := MIN_MOONS:
	set(value):
		var clamped := clampi(value, MIN_MOONS, MAX_MOONS)
		if clamped == moon_count and _moons.size() == clamped * layer_count():
			return
		moon_count = clamped
		_rebuild_moons()

var _orbit_time := 0.0
## Eclipse Eterno: draws the orbits, gives the moons a cyan halo and adds the
## counter-rotating outer layer.
var evolved := false:
	set(value):
		if value == evolved:
			return
		evolved = value
		_rebuild_moons()
var _moons: Array[EmberfallOrbitalMoon] = []

func _rebuild_moons() -> void:
	for m in _moons:
		if is_instance_valid(m):
			m.queue_free()
	_moons.clear()
	if not is_instance_valid(player_node):
		return
	for i in moon_count * layer_count():
		var moon := MOON_SCRIPT.new()
		player_node.add_child(moon)
		_moons.append(moon)

func layer_count() -> int:
	return 2 if evolved else 1

## Moon `i` of the whole set: inner layer first, then the outer one.
func moon_offset(i: int) -> Vector2:
	var slot := i % moon_count
	if i < moon_count:
		var angle := _orbit_time * ANGULAR_SPEED + TAU * float(slot) / float(moon_count)
		return Vector2(cos(angle) * RADIUS_X, sin(angle) * RADIUS_Y) * radius_scale
	var outer_angle := -_orbit_time * ANGULAR_SPEED * OUTER_SPEED + TAU * (float(slot) + 0.5) / float(moon_count)
	return Vector2(cos(outer_angle) * RADIUS_X, sin(outer_angle) * RADIUS_Y) * radius_scale * OUTER_SCALE

## Moons live under the player, so they go with this node explicitly.
func _exit_tree() -> void:
	for m in _moons:
		if is_instance_valid(m):
			m.queue_free()
	_moons.clear()

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_orbit_time += delta
	for i in _moons.size():
		var moon := _moons[i]
		if not is_instance_valid(moon):
			continue
		moon.position = moon_offset(i)
		# Passes in front of the player for the lower half of the orbit,
		# behind for the upper half — a cheap pseudo-depth cue for the 3/4
		# view. Done by reordering as a sibling of the player's own sprite
		# rather than with z_index: a negative z_index here read as invisible
		# instead of merely "behind" (same issue the fire/orbital auras hit
		# earlier), so this sidesteps it by reusing the trick that actually
		# worked there — moving in front of / behind the sprite in the tree.
		if is_instance_valid(player_node):
			player_node.move_child(moon, player_node.get_child_count() - 1 if moon.position.y >= 0.0 else 0)
		moon.evolved = evolved
		_check_hits(moon, i)
	if evolved:
		queue_redraw()

func _draw() -> void:
	if not evolved:
		return
	# Both orbits, each with runes drifting the way its moons turn.
	for layer in 2:
		var layer_scale := radius_scale * (OUTER_SCALE if layer == 1 else 1.0)
		var orbit := EmberfallFx.ellipse(Vector2.ZERO, RADIUS_X * layer_scale, RADIUS_Y * layer_scale, 64 if layer == 1 else 48)
		orbit.append(orbit[0])
		draw_polyline(orbit, Color(0.55, 0.9, 1.0, 0.30 if layer == 0 else 0.22), 2.0)
		var drift := _orbit_time * 0.5 * (-OUTER_SPEED if layer == 1 else 1.0)
		for i in 8:
			var a := drift + TAU * float(i) / 8.0
			var rune_at := Vector2(cos(a) * RADIUS_X, sin(a) * RADIUS_Y) * layer_scale
			draw_rect(Rect2(rune_at - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color("b9fbff", 0.7))

## Cooldown state lives as metadata on the enemy itself (same trick
## spawn_projectile already uses for pierce tracking), keyed per moon, so it
## is freed automatically with the enemy instead of accumulating forever in
## a dictionary here across an entire run's worth of spawned-and-killed
## enemies. Timed off `_orbit_time` (accumulated from the same `delta` this
## node's own movement uses) rather than wall-clock time, so it behaves
## identically in real play and in a manually-stepped headless test.
func _check_hits(moon: EmberfallOrbitalMoon, moon_index: int) -> void:
	if not is_instance_valid(game_ref):
		return
	var hit_cooldown: float = HIT_COOLDOWN * game_ref.haste_upgrade_multiplier()
	var meta_key := "orbital_moon_hit_%d" % moon_index
	for enemy in game_ref.enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		if moon.global_position.distance_to(enemy.global_position) > HIT_DISTANCE:
			continue
		var last: float = enemy.get_meta(meta_key, -hit_cooldown)
		if _orbit_time - last < hit_cooldown:
			continue
		enemy.set_meta(meta_key, _orbit_time)
		game_ref._apply_damage(enemy, damage, true, true, "orbital")
		if knockback_force > 0.0 and is_instance_valid(enemy) and is_instance_valid(player_node):
			enemy.knockback(player_node.global_position.direction_to(enemy.global_position) * knockback_force)
