extends Node2D
class_name EmberfallPoisonPool

## Lingering hazard left by Bomba Venenosa: any enemy standing inside gets
## re-poisoned every tick, so the DoT keeps refreshing while they linger.
## Drawn in code (§8): a translucent green pool with a wobbling edge and a
## few bubbles that rise and pop, instead of the opaque puddle sprite.

const FADE_IN := 0.18
const FADE_OUT := 0.4
const EDGE_POINTS := 28
## The edge wobbles in a loop of TAU seconds: its frames are built once and
## shared by every pool instead of rebuilding the outline each frame.
const EDGE_FRAMES := 48
static var _edge_meshes := {} # Vector2(frame, width / radius; 0 = filled) -> ArrayMesh

var radius := 55.0
var lifetime := 4.0
## Poison damage per second applied to whoever stands inside.
var tick_damage := 3
## Frasco Tóxico only (Peste Negra's pools keep the plain poison): direct
## damage every tick, how long the poison lasts after leaving the pool and
## how many times it stacks.
var direct_damage := 0
var poison_duration := 1.0
var stack_cap := 1
var game_ref: Node
## Ability or weapon the damage is credited to.
var source_id := "poison_bomb"
## Plaga Abisal: the pool slowly drifts toward the nearest enemy.
var chase_speed := 0.0
## It is slow: looking for the nearest enemy a few times a second is enough.
const PREY_INTERVAL := 0.2
var _prey_clock := 0.0
var _prey: EmberfallEnemy
var _elapsed := 0.0
var _tick_clock := 0.0
var _color := Color("8ee05a")
var _bubbles: Array[Vector3] = [] # x, y (unit disc), phase
var _sprite_layer: Node2D

## Set by apply_snapshot(): a pool restored from a saved run skips its
## landing burst (it already landed before the save).
var _restored := false

func to_snapshot() -> Dictionary:
	return {"kind": "pool", "pos": [global_position.x, global_position.y], "radius": radius, "lifetime": lifetime,
		"tick": tick_damage, "direct": direct_damage, "poison_duration": poison_duration,
		"stack_cap": stack_cap, "source": source_id, "chase": chase_speed, "elapsed": _elapsed, "tick_clock": _tick_clock}

func apply_snapshot(data: Dictionary) -> void:
	radius = clampf(RunSnapshot.f(data.get("radius"), radius), 1.0, 600.0)
	lifetime = clampf(RunSnapshot.f(data.get("lifetime"), lifetime), 0.0, 60.0)
	tick_damage = maxi(0, RunSnapshot.i(data.get("tick"), tick_damage))
	direct_damage = maxi(0, RunSnapshot.i(data.get("direct"), 0))
	poison_duration = clampf(RunSnapshot.f(data.get("poison_duration"), 1.0), 0.0, 10.0)
	stack_cap = clampi(RunSnapshot.i(data.get("stack_cap"), 1), 1, 5)
	source_id = RunSnapshot.s(data.get("source"), source_id)
	chase_speed = maxf(0.0, RunSnapshot.f(data.get("chase"), 0.0))
	_elapsed = clampf(RunSnapshot.f(data.get("elapsed"), 0.0), 0.0, lifetime)
	_tick_clock = RunSnapshot.f(data.get("tick_clock"), 0.0)
	_restored = true

## Callers set `radius` right after `.new()` but before `add_child()`, so by
## _ready() it already holds its final value — no need to build in _init().
func _ready() -> void:
	z_index = -1 # Keep the player visible above the lingering poison effect.
	material = EmberfallFx.additive()
	add_to_group(EmberfallAreaLayer.GROUP)
	EmberfallShape.set_reach(self, radius * 1.15)
	_color = AbilityCatalog.color("poison_bomb")
	if chase_speed > 0.0:
		_color = EmberfallFx.evolved_color(_color)
	for i in clampi(int(radius / 9.0), 5, 14):
		var p := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 0.75
		_bubbles.append(Vector3(p.x, p.y, randf()))
	if is_instance_valid(game_ref) and not _restored:
		game_ref.spawn_ring(global_position, _color, radius * 1.1, 0.3, 4.0)
		game_ref.spawn_sparks(global_position, _color, 8, 160.0)
	# Shared loop, not one per puddle (see SfxPlayer.start_poison_loop).
	SfxPlayer.start_poison_loop()
	tree_exiting.connect(SfxPlayer.stop_poison_loop)
	if EmberfallVfxArt.has("poison/burbuja"):
		_sprite_layer = EmberfallVfxArt.sprite_layer(self, _draw_bubbles)

## Bubble sprites (poison/burbuja/): one grow-and-pop cycle per bubble.
func _draw_bubbles(canvas: CanvasItem) -> void:
	var grow := minf(1.0, _elapsed / FADE_IN)
	var alpha := grow * clampf((lifetime - _elapsed) / FADE_OUT, 0.0, 1.0)
	var r := radius * (0.6 + 0.4 * grow)
	for bubble in _bubbles:
		var t := fposmod(_elapsed * 0.7 + bubble.z, 1.0)
		var at := Vector2(bubble.x, bubble.y) * r
		at = Vector2(round(at.x), round(at.y))
		EmberfallVfxArt.draw_progress(canvas, "poison/burbuja", t, at, Vector2.ONE * 16.0, Color(1, 1, 1, 0.9 * alpha))

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return
	if chase_speed > 0.0 and is_instance_valid(game_ref):
		_prey_clock -= delta
		if _prey_clock <= 0.0 or not is_instance_valid(_prey) or _prey.dead:
			_prey_clock = PREY_INTERVAL
			_prey = game_ref.nearest_from(game_ref.enemies, global_position, 400.0)
		if _prey:
			global_position = global_position.move_toward(_prey.global_position, chase_speed * delta)
	_tick_clock -= delta
	if _tick_clock <= 0.0:
		_tick_clock = 0.5
		_apply_tick()
	queue_redraw()
	if _sprite_layer:
		_sprite_layer.queue_redraw()

func _apply_tick() -> void:
	if not is_instance_valid(game_ref):
		return
	for enemy in game_ref.enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.dead or global_position.distance_to(enemy.global_position) >= radius:
			continue
		if direct_damage > 0 and game_ref._apply_damage(enemy, direct_damage, true, true, source_id, false):
			continue
		if is_instance_valid(enemy) and not enemy.dead:
			enemy.apply_poison(poison_duration, tick_damage, stack_cap, source_id)

## Outline at this moment for a pool of radius 1; `width` 0 = its filled area.
func _edge_mesh(width: float) -> ArrayMesh:
	var frame := int(_elapsed * EDGE_FRAMES / TAU) % EDGE_FRAMES
	var share := exp(snappedf(log(width), 0.1)) if width > 0.0 else 0.0
	var key := Vector2(frame, share)
	if not _edge_meshes.has(key):
		var time := TAU * float(frame) / float(EDGE_FRAMES)
		var edge := PackedVector2Array()
		for i in EDGE_POINTS:
			var a := TAU * float(i) / float(EDGE_POINTS)
			edge.append(Vector2.from_angle(a) * (1.0 + 0.05 * sin(a * 3.0 + time * 2.0) + 0.03 * sin(a * 5.0 - time * 3.0)))
		_edge_meshes[key] = EmberfallShape.band_mesh(edge, share, true) if share > 0.0 else EmberfallShape.fill_mesh(edge)
	return _edge_meshes[key]

## Ground tint, blended once with every other area (EmberfallAreaLayer).
func paint_area(canvas: CanvasItem) -> void:
	var grow := minf(1.0, _elapsed / FADE_IN)
	var r := radius * (0.6 + 0.4 * grow)
	canvas.draw_mesh(_edge_mesh(0.0), null, Transform2D(0.0, Vector2(r, r), 0.0, Vector2.ZERO), Color(_color, grow * clampf((lifetime - _elapsed) / FADE_OUT, 0.0, 1.0)))

func _draw() -> void:
	var grow := minf(1.0, _elapsed / FADE_IN)
	var alpha := grow * clampf((lifetime - _elapsed) / FADE_OUT, 0.0, 1.0)
	var r := radius * (0.6 + 0.4 * grow)
	var place := Transform2D(0.0, Vector2(r, r), 0.0, Vector2.ZERO)
	draw_mesh(_edge_mesh(6.0 / r), null, place, Color(_color, 0.3 * alpha))
	draw_mesh(_edge_mesh(2.5 / r), null, place, Color(_color.lightened(0.25), 0.75 * alpha))
	# Bubbles: grow for most of their cycle, then pop as a thin ring.
	if _sprite_layer:
		return
	for bubble in _bubbles:
		var t := fposmod(_elapsed * 0.7 + bubble.z, 1.0)
		var at := Vector2(bubble.x, bubble.y) * r
		if t < 0.8:
			var size := 2.0 + 3.0 * floorf(t * 4.0) / 4.0
			at.y -= floorf(t * 4.0) * 1.5
			at = Vector2(round(at.x / 2.0) * 2.0, round(at.y / 2.0) * 2.0)
			draw_rect(Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(_color.lightened(0.2), 0.6 * alpha))
		else:
			var pop := (t - 0.8) / 0.2
			draw_arc(at, 5.5 + 5.0 * pop, 0.0, TAU, 12, Color(1, 1, 1, 0.6 * (1.0 - pop) * alpha), 1.5)
			for shard in 4:
				var dir := Vector2.RIGHT.rotated(TAU * float(shard) / 4.0)
				var spark_at := at + dir * (3.0 + pop * 5.0)
				draw_rect(Rect2(spark_at - Vector2.ONE, Vector2(2.0, 2.0)), Color(1, 1, 1, (1.0 - pop) * alpha))
