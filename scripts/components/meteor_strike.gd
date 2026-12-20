extends Node2D
class_name EmberfallMeteorStrike

## Lluvia de Meteoros: a ground marker fills in during `telegraph`, then the
## meteor lands, damages and burns everything in `radius`. The marker is the
## player's warning too, so it reads the same as a boss telegraph.

var game_ref: Node
## Ability or weapon the damage is credited to.
var source_id := "meteor"
var radius := 50.0
var damage := 30
var telegraph := 0.7
var burn_duration := 2.0
## Cataclismo: the giant meteor gets a crimson marker and a bigger impact.
var cataclysm := false
var _age := 0.0
var _landed := false
## Sprite art: rune marker, rock and a one-shot impact (meteor/marca, roca,
## impacto). With the impact art the node lives IMPACT_TIME longer after
## landing, only to draw it; damage still happens once in _land().
const IMPACT_TIME := 0.36
var _impact_age := -1.0

func _ready() -> void:
	z_index = 2
	add_to_group(EmberfallAreaLayer.GROUP)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_age += delta
	if _impact_age >= 0.0:
		_impact_age += delta
		if _impact_age >= IMPACT_TIME:
			queue_free()
	elif not _landed and _age >= telegraph:
		_land()
	queue_redraw()

func _land() -> void:
	_landed = true
	remove_from_group(EmberfallAreaLayer.GROUP)
	z_index = -1 # The blast stays on the ground, under the enemies.
	SfxPlayer.play("abilities/area_explosion.wav")
	if is_instance_valid(game_ref):
		for enemy in game_ref.enemies:
			if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) < radius:
				enemy.apply_burn(burn_duration, maxi(2, damage / 8), source_id)
				game_ref._apply_damage(enemy, damage, true, true, source_id)
		var fire := Color("ff5a3a") if cataclysm else Color("ff8a3d")
		game_ref.spawn_ring(global_position, fire, radius * 1.15, 0.4, 7.0, true, true)
		game_ref.spawn_ring(global_position, Color("ffd38a"), radius * 0.6, 0.25, 4.0, false, true)
		game_ref.spawn_sparks(global_position, fire, clampi(int(radius / 6.0), 8, 24), 260.0, true)
		if cataclysm:
			game_ref.spawn_ring(global_position, EmberfallFx.GOLD, radius * 1.4, 0.55, 4.0, false, true)
			game_ref.spawn_sparks(global_position, EmberfallFx.GOLD, 16, 380.0, true)
	if EmberfallVfxArt.has("meteor/impacto"):
		_impact_age = 0.0
	else:
		queue_free()

## Same footprint as the damage (a circle of `radius`): a rune marker that
## fills toward the center, and the rock falling in with a fire trail.
func _draw() -> void:
	if _impact_age >= 0.0:
		var tint := Color(1, 1, 1, EmberfallVfxArt.flash_alpha())
		EmberfallVfxArt.draw_progress(self, "meteor/impacto", _impact_age / IMPACT_TIME, Vector2.ZERO, Vector2.ONE * radius * (3.0 if cataclysm else 2.6), tint)
		return
	var progress := clampf(_age / telegraph, 0.0, 1.0)
	var fire := Color(1.0, 0.32, 0.22) if cataclysm else Color(1.0, 0.55, 0.2)
	# Rune marker sprite: same footprint as the damage circle (art fills ~97%).
	# Slightly see-through so enemies standing on the marker stay readable.
	var marker_tint := Color(1.0, 0.7, 0.65, 0.8) if cataclysm else Color(1, 1, 1, 0.8)
	if EmberfallVfxArt.draw_progress(self, "meteor/marca", progress, Vector2.ZERO, Vector2.ONE * radius * 2.06, marker_tint):
		_draw_cataclysm_ring(progress)
		_draw_rock(progress, fire)
		return
	EmberfallShape.disc(self, Vector2.ZERO, radius * progress, Color(fire, 0.16))
	EmberfallShape.arc(self, Vector2.ZERO, radius, 0.0, TAU, Color(1.0, 0.65, 0.3, 0.2 + progress * 0.2), 7.0)
	EmberfallShape.arc(self, Vector2.ZERO, radius, 0.0, TAU, Color(1.0, 0.65, 0.3, 0.45 + progress * 0.5), 3.0)
	# Eight rune ticks around the edge, turning slowly and closing in.
	for i in 8:
		var a := TAU * float(i) / 8.0 + _age * 1.5
		var dir := Vector2.from_angle(a)
		draw_line(dir * radius * 0.82, dir * radius * (0.82 - 0.12 * progress) , Color(1.0, 0.8, 0.45, 0.4 + 0.5 * progress), 3.5)
		# Rune blocks close toward the center as the impact becomes imminent.
		var rune_at := dir * radius * (0.92 - progress * 0.10)
		var rune_size := 4.0 + progress * 2.0
		draw_rect(Rect2(rune_at - Vector2.ONE * rune_size * 0.5, Vector2.ONE * rune_size), Color(1.0, 0.8, 0.45, 0.45 + 0.5 * progress))
	_draw_cataclysm_ring(progress)
	_draw_rock(progress, fire)

## Ground tint, blended once with every other area (EmberfallAreaLayer).
func paint_area(canvas: CanvasItem) -> void:
	var progress := clampf(_age / telegraph, 0.0, 1.0)
	var fire := Color(1.0, 0.32, 0.22) if cataclysm else Color(1.0, 0.55, 0.2)
	EmberfallShape.disc(canvas, Vector2.ZERO, radius, Color(fire, 0.4 + 0.6 * progress))

func _draw_cataclysm_ring(progress: float) -> void:
	if cataclysm:
		# Second rune ring outside, turning the other way.
		for i in 12:
			var a := TAU * float(i) / 12.0 - _age * 1.0
			EmberfallShape.arc(self, Vector2.ZERO, radius * 1.08, a, 0.28, Color(EmberfallFx.GOLD, 0.25 + 0.5 * progress), 2.0)

## The rock: big trail of fire behind it, dark core with a hot rim (or the
## meteor/roca sprite over the same glow and trail).
func _draw_rock(progress: float, fire: Color) -> void:
	var start := Vector2(-60.0, -220.0)
	var rock := start * (1.0 - progress * progress)
	var size := 10.0 + radius * 0.12
	var back := start.normalized()
	for i in 6:
		var k := float(i) / 6.0
		var pixel_at := rock + back * (8.0 + 9.0 * i) * (1.0 + size * 0.05)
		var pixel_size := maxf(2.0, size * (1.0 - k * 0.8) * 0.65)
		draw_rect(Rect2(pixel_at - Vector2.ONE * pixel_size * 0.5, Vector2.ONE * pixel_size), Color(1.0, 0.45 + 0.3 * k, 0.15, 0.55 * (1.0 - k)))
	EmberfallFx.glow(self, rock, size * 2.6, fire, 0.6)
	if EmberfallVfxArt.draw_frames(self, "meteor/roca", _age, 6.0, rock, Vector2.ONE * size * 2.3):
		return
	EmberfallShape.disc(self, rock, size, Color("ff7a3d"))
	EmberfallShape.disc(self, rock + Vector2(1, 1), size * 0.7, Color("5a2a1c"))
	EmberfallShape.disc(self, rock - Vector2(1.5, 1.5), size * 0.3, Color("ffd38a"))
