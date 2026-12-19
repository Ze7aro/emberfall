extends Node2D
class_name EmberfallSkillProjectile

## Shared projectile for the active abilities (Dagas, Hacha Bumerán,
## Esquirla, Familiar). Hit-tests by distance against game_ref.enemies like
## every other ability, instead of going through game_world's basic-attack
## loop, so it never picks up hero-only effects (guaranteed status, etc.).
## Drawn in code with the shared look (EmberfallFx, PLAN_FINALIZACION §8):
## white core, ability color, additive halo and a short fading trail.

enum Mode { STRAIGHT, BOOMERANG, SPIRAL, BOUNCE }
enum Style { DAGGER, AXE, SHARD, BOLT }

signal bounced(at: Vector2, new_direction: Vector2)

var game_ref: Node
var mode: int = Mode.STRAIGHT
var style: int = Style.DAGGER
var color := Color("2de1d0")
var direction := Vector2.RIGHT
var speed := 600.0
var damage := 10
var lifetime := 1.0
## Enemies this can hit before disappearing; -1 = unlimited.
var pierce := 0
## Seconds before the same enemy can be hit again; 0 = only once ever.
var rehit_interval := 0.0
var hit_radius := 22.0
var bounces := 0
## BOOMERANG: distance travelled before turning back toward `return_target`.
var out_distance := 220.0
var return_target: Node2D
var visual_scale := 1.0
## Ability id credited in the result screen's damage ranking.
var source_id := ""
## Evolved abilities draw bigger and shifted toward gold.
var evolved := false

## The drawn shapes were sized for the old, smaller hero.
const FX_SCALE := 1.5
const TRAIL_LENGTH := {Style.DAGGER: 6, Style.AXE: 0, Style.SHARD: 5, Style.BOLT: 6}
var _trail: Array[Vector2] = [] # global positions, oldest first

var _age := 0.0
var _hue_seed := randf()
var _travelled := 0.0
var _returning := false
var _hits := 0
var _last_hit := {} # instance_id -> _age

## Sprite bodies drawn on a normal-blend layer above the additive glow/trail.
const SPRITE_FOLDERS := {Style.DAGGER: "daggers", Style.SHARD: "shard", Style.BOLT: "familiar_bolt"}
const EVOLVED_TINT := Color(1.0, 0.88, 0.62)
var _sprite_layer: Node2D

func _ready() -> void:
	# Trails and halos on one layer, sprites on the next: each batches.
	z_index = 2
	# The axe is a solid sprite; additive blending would wash it out.
	if not (style == Style.AXE and not EmberfallVfxArt.frames("hacha").is_empty()):
		material = EmberfallFx.additive()
	else:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if evolved:
		color = EmberfallFx.evolved_color(color)
		visual_scale *= 1.25
	var folder: String = SPRITE_FOLDERS.get(style, "")
	if folder != "" and EmberfallVfxArt.has(folder):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_sprite)
		_sprite_layer.z_index = 1

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_trail.append(global_position)
	if _trail.size() > int(TRAIL_LENGTH.get(style, 0)):
		_trail.pop_front()
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	match mode:
		Mode.BOOMERANG:
			_move_boomerang(delta)
		Mode.SPIRAL:
			direction = direction.rotated(4.0 / (1.0 + _age * 1.5) * delta)
			global_position += direction * speed * delta
		Mode.BOUNCE:
			global_position += direction * speed * delta
			_bounce_off_screen()
		_:
			global_position += direction * speed * delta
	_check_hits()
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _move_boomerang(delta: float) -> void:
	if not _returning:
		global_position += direction * speed * delta
		_travelled += speed * delta
		if _travelled >= out_distance:
			_returning = true
			_last_hit.clear() # the way back can hit the same enemies again
		return
	if not is_instance_valid(return_target):
		queue_free()
		return
	var to_target := return_target.global_position - global_position
	if to_target.length() < 24.0:
		queue_free()
		return
	direction = to_target.normalized()
	global_position += direction * speed * 1.15 * delta

## Bounds are the visible screen around the player (camera has no zoom).
func _bounce_off_screen() -> void:
	if not is_instance_valid(game_ref) or not is_instance_valid(game_ref.player):
		return
	var half := get_viewport_rect().size * 0.5
	var center: Vector2 = game_ref.player.global_position
	var bounced_now := false
	if absf(global_position.x - center.x) > half.x:
		direction.x = -signf(global_position.x - center.x) * absf(direction.x)
		bounced_now = true
	if absf(global_position.y - center.y) > half.y:
		direction.y = -signf(global_position.y - center.y) * absf(direction.y)
		bounced_now = true
	if not bounced_now:
		return
	if bounces <= 0:
		queue_free()
		return
	bounces -= 1
	if is_instance_valid(game_ref):
		game_ref.spawn_sparks(global_position, color, 4, 120.0)
	bounced.emit(global_position, direction)

func _check_hits() -> void:
	if not is_instance_valid(game_ref):
		return
	var effective_rehit_interval: float = rehit_interval * game_ref.haste_upgrade_multiplier()
	for enemy in game_ref.enemies_near(global_position, hit_radius + 18.0):
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		if global_position.distance_to(enemy.global_position) > hit_radius + 18.0:
			continue
		var key: int = enemy.get_instance_id()
		if _last_hit.has(key) and (effective_rehit_interval <= 0.0 or _age - float(_last_hit[key]) < effective_rehit_interval):
			continue
		_last_hit[key] = _age
		game_ref._apply_damage(enemy, damage, true, true, source_id)
		game_ref._spawn_impact_flash(enemy.global_position, color)
		_hits += 1
		if pierce >= 0 and _hits > pierce:
			queue_free()
			return

func _draw() -> void:
	var local_trail := PackedVector2Array()
	for point in _trail:
		local_trail.append(to_local(point))
	match style:
		Style.DAGGER:
			EmberfallFx.trail(self, local_trail, color, 5.0 * (visual_scale * FX_SCALE))
			draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE * (visual_scale * FX_SCALE))
			EmberfallFx.glow(self, Vector2(2, 0), 13.0, color, 0.35)
			if _sprite_layer:
				return
			# Long thin blade, a hilt, and a white edge down the middle.
			draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(-2, 3.2), Vector2(-7, 0), Vector2(-2, -3.2)]), color)
			draw_line(Vector2(-6, 0), Vector2(13, 0), Color(1, 1, 1, 0.95), 1.4)
			draw_line(Vector2(-7, -4.5), Vector2(-7, 4.5), color.lightened(0.3), 2.0)
			# A rune glint travels along the blade, like a quick pixel-art highlight.
			var glint_x := lerpf(-2.0, 12.0, fposmod(_age * 2.8, 1.0))
			draw_rect(Rect2(Vector2(glint_x - 1.0, -1.0), Vector2(2.0, 2.0)), Color.WHITE)
		Style.AXE:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (visual_scale * FX_SCALE))
			var spin := _age * 15.0
			var axe_frames := EmberfallVfxArt.frames("hacha")
			if axe_frames.is_empty():
				EmberfallFx.glow(self, Vector2.ZERO, 22.0, color, 0.25)
			# Motion blur: two faint arcs trailing each blade.
			for i in 2:
				var a := spin + PI * i
				EmberfallShape.arc(self, Vector2.ZERO, 15.0, a - 1.6, 1.6, Color(color, 0.35), 7.0)
				EmberfallShape.arc(self, Vector2.ZERO, 17.0, a - 0.8, 0.8, Color(1, 1, 1, 0.35), 2.0)
			if not axe_frames.is_empty():
				# Sprite spun in code (smooth) rather than stepping through the
				# 4 drawn angles; evolutions get the gold tint.
				var axe: Texture2D = axe_frames[0]
				var k := 42.0 / float(maxi(axe.get_width(), axe.get_height()))
				var tint := Color(1.0, 0.88, 0.62) if evolved else Color.WHITE
				# Two crisp afterimages make the spin legible without a soft blur.
				for ghost in 2:
					draw_set_transform(Vector2.ZERO, spin - 0.42 * float(ghost + 1), Vector2.ONE * (visual_scale * FX_SCALE) * k)
					draw_texture(axe, -axe.get_size() * 0.5, Color(tint, 0.18 - 0.05 * ghost))
				draw_set_transform(Vector2.ZERO, spin, Vector2.ONE * (visual_scale * FX_SCALE) * k)
				draw_texture(axe, -axe.get_size() * 0.5, tint)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				return
			for i in 2:
				var dir := Vector2.RIGHT.rotated(spin + PI * i)
				var side := dir.orthogonal()
				var blade := PackedVector2Array([dir * 5.0, dir * 15.0 + side * 10.0, dir * 20.0, dir * 15.0 - side * 7.0])
				draw_colored_polygon(blade, color)
				draw_line(dir * 15.0 + side * 10.0, dir * 20.0, Color.WHITE, 2.0)
				draw_line(dir * 20.0, dir * 15.0 - side * 7.0, Color.WHITE, 2.0)
			draw_line(Vector2.RIGHT.rotated(spin) * 6.0, Vector2.RIGHT.rotated(spin + PI) * 6.0, Color("cfc6dc"), 3.0)
			EmberfallShape.disc(self, Vector2.ZERO, 3.5, Color("3b2457"))
		Style.SHARD:
			# Prisma Infinito: the crystal cycles through the rainbow.
			var tint := Color.from_hsv(fposmod(_age * 0.9 + _hue_seed, 1.0), 0.45, 1.0) if evolved else color
			# Afterimages along the path instead of a line trail.
			for i in local_trail.size():
				var k := float(i + 1) / float(local_trail.size() + 1)
				_draw_shard(local_trail[i], Color(tint, 0.35 * k), 0.75 + 0.25 * k, false)
			EmberfallFx.glow(self, Vector2.ZERO, 16.0 * (visual_scale * FX_SCALE), tint, 0.4)
			if _sprite_layer:
				return
			_draw_shard(Vector2.ZERO, tint, 1.0, true)
			# A square glint rotates over the facet; evolutions keep their prism hue.
			var glint_angle := _age * 9.0 + 0.7
			var glint_at := Vector2.RIGHT.rotated(glint_angle) * 6.0 * visual_scale * FX_SCALE
			draw_rect(Rect2(glint_at - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color.WHITE)
		Style.BOLT:
			EmberfallFx.trail(self, local_trail, color, 6.0 * (visual_scale * FX_SCALE))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (visual_scale * FX_SCALE))
			EmberfallFx.glow(self, Vector2.ZERO, 12.0, color, 0.5)
			if not _sprite_layer:
				EmberfallShape.disc(self, Vector2.ZERO, 4.5, color)
				EmberfallShape.disc(self, Vector2.ZERO, 2.4, Color.WHITE)

## Sprite bodies on the normal-blend layer. Sizes match the drawn fallbacks.
func _draw_sprite(canvas: CanvasItem) -> void:
	var s := visual_scale * FX_SCALE
	var tint := EVOLVED_TINT if evolved else Color.WHITE
	match style:
		Style.DAGGER:
			# The frame is 64×32 with the blade in its middle; point along travel.
			canvas.draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE * s)
			EmberfallVfxArt.draw_frames(canvas, "daggers", _age, 12.0, Vector2.ZERO, Vector2(46.0, 23.0), tint)
		Style.SHARD:
			# Prisma Infinito keeps its rainbow cycle as a tint over the crystal.
			if evolved:
				tint = Color.from_hsv(fposmod(_age * 0.9 + _hue_seed, 1.0), 0.3, 1.0)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * s)
			EmberfallVfxArt.draw_frames(canvas, "shard", _age, 10.0, Vector2.ZERO, Vector2(30.0, 30.0), tint)
		Style.BOLT:
			# The wisp's tail points left in the art, so it trails behind.
			canvas.draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE * s)
			EmberfallVfxArt.draw_frames(canvas, "familiar_bolt", _age, 10.0, Vector2.ZERO, Vector2(22.0, 22.0), tint)

## Spinning crystal: colored rhombus with a white inner facet.
func _draw_shard(at: Vector2, tint: Color, scale_factor: float, with_core: bool) -> void:
	var s := scale_factor * (visual_scale * FX_SCALE)
	var r := Vector2.RIGHT.rotated(_age * 9.0)
	var o := r.orthogonal()
	EmberfallShape.rhombus(self, at, r * 12.0 * s, o * 6.0 * s, tint)
	if with_core:
		draw_colored_polygon(PackedVector2Array([at + r * 6.0 * s, at + o * 2.5 * s, at - r * 2.0 * s, at - o * 2.5 * s]), Color(1, 1, 1, 0.95))
