extends Node2D
class_name EmberfallMeteorStrike

## Lluvia de Meteoros: an arcane circle forms on the ground during
## `telegraph` (ring drawn clockwise, then its runes, then the activation
## glow) and only when it is complete does the meteor land, damaging and
## burning everything in `radius`. The circle sits above the floor and under
## enemies and the hero; the falling rock is drawn over everything.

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
## Sprite art: the falling rock and a one-shot impact (meteor/roca,
## meteor/impacto). With the impact art the node lives IMPACT_TIME longer after
## landing, only to draw it; damage still happens once in _land().
const IMPACT_TIME := 0.36
var _impact_age := -1.0

## Circle art (assets/habilidades/efectos/emberfall_circulos_reales): three
## 128 px frames blended by its shader. The ring fills ~97% of the frame.
const CIRCLE_DIR := "res://assets/habilidades/efectos/emberfall_circulos_reales/arcane_circles/"
const CIRCLE_SHADER := preload(CIRCLE_DIR + "arcane_circle.gdshader")
const CIRCLE_BORDER := preload(CIRCLE_DIR + "frame_00.webp")
const CIRCLE_COMPLETE := preload(CIRCLE_DIR + "frame_01.webp")
const CIRCLE_ACTIVATED := preload(CIRCLE_DIR + "frame_02.webp")
const CIRCLE_ART_SIZE := 128.0
## Absolute z: over the floor and its decor (-100..-98), under enemy shadows
## (-2), ground effects (-1), enemies and the hero (0).
const CIRCLE_Z := -3
## Share of the telegraph for each phase, as in the art's own timing
## (0.6 + 0.3 + 0.1 s for 1 s; 1.8 + 0.9 + 0.3 s for 3 s).
const BORDER_SHARE := 0.6
const DETAILS_SHARE := 0.3
var circle: Sprite2D
var _circle_material: ShaderMaterial

func _ready() -> void:
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_circle()

func _build_circle() -> void:
	_circle_material = ShaderMaterial.new()
	_circle_material.shader = CIRCLE_SHADER
	_circle_material.set_shader_parameter("complete_tex", CIRCLE_COMPLETE)
	_circle_material.set_shader_parameter("activated_tex", CIRCLE_ACTIVATED)
	circle = Sprite2D.new()
	circle.texture = CIRCLE_BORDER
	circle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	circle.material = _circle_material
	circle.z_as_relative = false
	circle.z_index = CIRCLE_Z
	circle.scale = Vector2.ONE * radius * 2.06 / CIRCLE_ART_SIZE
	# Cataclismo: the same circle, redder.
	if cataclysm:
		circle.modulate = Color(1.0, 0.72, 0.66)
	add_child(circle)
	_update_circle(0.0)

## Drives the shader from the meteor's own clock, so it pauses with the run
## and follows the hourglass speed.
func _update_circle(progress: float) -> void:
	if _circle_material == null:
		return
	var details_end := BORDER_SHARE + DETAILS_SHARE
	_circle_material.set_shader_parameter("border_progress", clampf(progress / BORDER_SHARE, 0.0, 1.0))
	_circle_material.set_shader_parameter("details_opacity", _ease(clampf((progress - BORDER_SHARE) / DETAILS_SHARE, 0.0, 1.0)))
	_circle_material.set_shader_parameter("activation", _ease(clampf((progress - details_end) / (1.0 - details_end), 0.0, 1.0)))

static func _ease(t: float) -> float:
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_age += delta
	if _impact_age >= 0.0:
		_impact_age += delta
		if _impact_age >= IMPACT_TIME:
			queue_free()
	elif not _landed:
		_update_circle(clampf(_age / telegraph, 0.0, 1.0))
		if _age >= telegraph:
			_land()
	queue_redraw()

func _land() -> void:
	_landed = true
	if is_instance_valid(circle):
		circle.queue_free()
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

## The impact after landing; before it, only the rock falling in (the
## circle under it is its own sprite).
func _draw() -> void:
	if _impact_age >= 0.0:
		var tint := Color(1, 1, 1, EmberfallVfxArt.flash_alpha())
		EmberfallVfxArt.draw_progress(self, "meteor/impacto", _impact_age / IMPACT_TIME, Vector2.ZERO, Vector2.ONE * radius * (3.0 if cataclysm else 2.6), tint)
		return
	if _landed:
		return
	var progress := clampf(_age / telegraph, 0.0, 1.0)
	_draw_rock(progress, Color(1.0, 0.32, 0.22) if cataclysm else Color(1.0, 0.55, 0.2))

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
