extends Node2D
class_name EmberfallFrostZone

## Lingering hazard left by Ventisca: chills and damages anything caught
## inside on a steady tick for its whole lifetime. Drawn in code (§8): a
## violent ring of wind, dense snow and inward-pulling gusts. The player stays
## in front of the storm so its stronger silhouette does not hide gameplay.

const TICK_INTERVAL := 0.5
const FADE_IN := 0.25
const FADE_OUT := 0.5

var radius := 70.0
var lifetime := 7.0
var tick_damage := 6
var freeze_duration := 0.6
var game_ref: Node
## Invierno Perpetuo: snow crystals turn around the edge.
var evolved := false
var _elapsed := 0.0
var _tick_clock := 0.0
var _color := Color("8fd8ff")
var _flakes: Array[Vector3] = [] # x, y (unit disc), phase
var _sprite_layer: Node2D
const SHARD_SIZE := 16.0

## Callers set `radius`/`tick_damage`/`lifetime` right after `.new()` but
## before `add_child()`, so by _ready() they already hold their final value.
## Set by apply_snapshot(): a restored zone already landed (and already hit
## on landing) before the save, so it must not hit again on entering the tree.
var _restored := false

func to_snapshot() -> Dictionary:
	return {"kind": "frost", "pos": [global_position.x, global_position.y], "radius": radius, "lifetime": lifetime,
		"tick": tick_damage, "freeze": freeze_duration, "elapsed": _elapsed, "tick_clock": _tick_clock}

func apply_snapshot(data: Dictionary) -> void:
	radius = clampf(RunSnapshot.f(data.get("radius"), radius), 1.0, 600.0)
	lifetime = clampf(RunSnapshot.f(data.get("lifetime"), lifetime), 0.0, 60.0)
	tick_damage = maxi(0, RunSnapshot.i(data.get("tick"), tick_damage))
	freeze_duration = clampf(RunSnapshot.f(data.get("freeze"), freeze_duration), 0.0, 10.0)
	_elapsed = clampf(RunSnapshot.f(data.get("elapsed"), 0.0), 0.0, lifetime)
	_tick_clock = RunSnapshot.f(data.get("tick_clock"), 0.0)
	_restored = true

func _ready() -> void:
	z_index = -1 # Keep the player visible above the blizzard effect.
	material = EmberfallFx.additive()
	add_to_group(EmberfallAreaLayer.GROUP)
	EmberfallShape.set_reach(self, radius * 1.15)
	_color = AbilityCatalog.color("blizzard")
	for i in clampi(int(radius / 3.0), 28, 64):
		_flakes.append(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf()))
	if not _restored:
		_apply_tick() # hits immediately on landing instead of waiting a full tick
	if EmberfallVfxArt.has("blizzard/esquirla"):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_shards)

## Ice shard sprites (blizzard/esquirla/) replace the six fragment blocks that
## turn along the inner edge of the gale.
func _draw_shards(canvas: CanvasItem) -> void:
	var alpha := _fade_alpha()
	var r := radius * (0.85 + 0.15 * minf(1.0, _elapsed / FADE_IN))
	var spin := _elapsed * 2.4
	for i in 6:
		var a := spin * 1.35 + TAU * float(i) / 6.0
		var at := Vector2.from_angle(a) * r * 0.82
		at = Vector2(round(at.x), round(at.y))
		EmberfallVfxArt.draw_frames(canvas, "blizzard/esquirla", _elapsed + float(i) * 0.21, 7.0, at, Vector2.ONE * SHARD_SIZE, Color(1, 1, 1, 0.9 * alpha))

func _fade_alpha() -> float:
	var alpha := minf(1.0, _elapsed / FADE_IN)
	if lifetime < INF:
		alpha *= clampf((lifetime - _elapsed) / FADE_OUT, 0.0, 1.0)
	return alpha

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	_tick_clock -= delta
	if _tick_clock <= 0.0:
		_tick_clock = TICK_INTERVAL
		# Invierno Perpetuo never ends, so Enfriamiento shortens its tick.
		if lifetime == INF and is_instance_valid(game_ref):
			_tick_clock *= game_ref.cooldown_multiplier()
		_apply_tick()
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _apply_tick() -> void:
	if not is_instance_valid(game_ref):
		return
	for enemy in game_ref.enemies:
		if is_instance_valid(enemy) and not enemy.dead and global_position.distance_to(enemy.global_position) < radius:
			game_ref._apply_damage(enemy, tick_damage, true, true, "blizzard", false)
			enemy.apply_freeze(freeze_duration)

## Ground tint, blended once with every other area (EmberfallAreaLayer).
func paint_area(canvas: CanvasItem) -> void:
	EmberfallShape.disc(canvas, Vector2.ZERO, radius * (0.85 + 0.15 * minf(1.0, _elapsed / FADE_IN)), Color(_color, _fade_alpha()))

func _draw() -> void:
	var alpha := _fade_alpha()
	var r := radius * (0.85 + 0.15 * minf(1.0, _elapsed / FADE_IN))
	var intensity := 0.82 + 0.18 * sin(_elapsed * 11.0)
	# The outer wall churns in broken rings, with a second current turning back.
	var spin := _elapsed * 2.4
	EmberfallShape.arc(self, Vector2.ZERO, r * 0.98, spin, 4.4, Color(_color, 0.52 * alpha * intensity), 7.0)
	EmberfallShape.arc(self, Vector2.ZERO, r * 0.88, -spin * 0.72, 4.9, Color(1, 1, 1, 0.7 * alpha), 3.0)
	EmberfallShape.arc(self, Vector2.ZERO, r * 0.58, spin * 0.8, 3.8, Color(_color.lightened(0.25), 0.34 * alpha), 4.0)
	# Angled gusts rake inward from the storm wall instead of sitting as a calm circle.
	for i in 14:
		var a := spin + TAU * float(i) / 14.0
		var dir := Vector2.from_angle(a)
		var tangent := dir.orthogonal()
		var sway := sin(_elapsed * 7.0 + float(i) * 1.9) * r * 0.045
		var outer := dir * r * 1.06
		var middle := dir * r * 0.91 + tangent * sway
		var inner := dir * r * (0.69 + 0.04 * sin(_elapsed * 5.0 + i)) + tangent * sway * 0.55
		outer = Vector2(round(outer.x / 3.0) * 3.0, round(outer.y / 3.0) * 3.0)
		middle = Vector2(round(middle.x / 3.0) * 3.0, round(middle.y / 3.0) * 3.0)
		inner = Vector2(round(inner.x / 3.0) * 3.0, round(inner.y / 3.0) * 3.0)
		draw_line(outer, middle, Color(_color.lightened(0.15), 0.5 * alpha * intensity), 5.0)
		draw_line(middle, inner, Color(1, 1, 1, 0.72 * alpha * intensity), 3.0)
	# Fast rotating fragments mark the inner edge of the gale.
	for i in (0 if _sprite_layer else 6):
		var a := spin * 1.35 + TAU * float(i) / 6.0
		var rune_at := Vector2.from_angle(a) * r * 0.82
		draw_rect(Rect2(rune_at - Vector2(3.0, 5.0), Vector2(6.0, 10.0)), Color(_color.lightened(0.35), 0.72 * alpha * intensity))
	if evolved:
		for i in 6:
			var at := Vector2.from_angle(-spin * 0.7 + TAU * float(i) / 6.0) * r * 0.9
			for arm in 3:
				var d := Vector2.from_angle(spin * 2.0 + PI * float(arm) / 3.0) * 4.5
				draw_line(at - d * 1.6, at + d * 1.6, Color(1, 1, 1, 0.75 * alpha), 2.0)
	# Dense snow and ice fragments sweep sideways through the whole storm.
	for flake in _flakes:
		var fall_speed := 0.65 + flake.z * 0.55
		var y := fposmod(flake.y + _elapsed * fall_speed + flake.z, 2.0) - 1.0
		var x := flake.x + sin(_elapsed * 3.2 + flake.z * TAU) * 0.15 - y * 0.28
		var p := Vector2(x, y)
		var edge := 1.0 - p.length()
		if edge <= 0.0:
			continue
		var k := minf(1.0, edge * 4.0) * alpha * intensity
		var flake_at := p * r
		flake_at = Vector2(round(flake_at.x / 2.0) * 2.0, round(flake_at.y / 2.0) * 2.0)
		var flake_size := 2.0 if flake.z < 0.55 else 4.0
		draw_rect(Rect2(flake_at - Vector2.ONE * flake_size * 0.5, Vector2.ONE * flake_size), Color(1, 1, 1, 0.9 * k))
		var streak := 5.0 + flake.z * 5.0
		draw_rect(Rect2(flake_at - Vector2(0.5, streak * 0.5), Vector2(1.0, streak)), Color(_color.lightened(0.35), 0.55 * k))
