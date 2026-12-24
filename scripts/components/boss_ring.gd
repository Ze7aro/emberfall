extends Node2D

## The boss's arena on the open maps: a circle of runes that closes around the
## hero when the boss appears. Neither of them can leave it while the boss
## lives; whatever was left outside stays outside. The boss rises inside, harmless until the ring is closed.
## (The daily dungeons are closed already: see EmberfallDungeonArena.)

const RADIUS := 420.0
const START_RADIUS := 760.0
const CLOSE_TIME := 1.2
const BOSS_DISTANCE := 270.0
## How far inside the line each of them is stopped.
const HERO_MARGIN := 22.0
const BOSS_MARGIN := 40.0
const FADE_TIME := 0.4
const POSTS := 40

var game: Node2D
var color := Color("8a5cf0")
var _boss: EmberfallEnemy
var _age := 0.0
var _fade := 0.0 # counts up once the boss is gone

func setup(world: Node2D, center: Vector2, tint: Color) -> void:
	game = world
	position = center
	color = tint
	z_index = 2

func _ready() -> void:
	EmberfallShape.set_reach(self, START_RADIUS + 60.0)

## Holds the boss still while the ring closes; `closed` skips that (a run
## that is being resumed).
func attach_boss(boss: EmberfallEnemy, closed := false) -> void:
	_boss = boss
	if closed:
		_age = CLOSE_TIME
		return
	_boss.set_physics_process(false)
	_show_boss(0.0)

func is_closed() -> bool:
	return _age >= CLOSE_TIME

func radius() -> float:
	var t := clampf(_age / CLOSE_TIME, 0.0, 1.0)
	return lerpf(START_RADIUS, RADIUS, 1.0 - pow(1.0 - t, 3.0))

func _show_boss(t: float) -> void:
	_boss.scale = Vector2.ONE * lerpf(0.3, 1.0, t)
	_boss.modulate.a = t

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	queue_redraw()
	if not is_instance_valid(_boss) or _boss.dead:
		_fade += delta
		if _fade >= FADE_TIME:
			queue_free()
		return
	var was_closed := is_closed()
	_age += delta
	if not was_closed:
		_show_boss(clampf(_age / CLOSE_TIME, 0.0, 1.0))
		if is_closed():
			_boss.set_physics_process(true)
			game.player.shake(0.3, 7.0)
			SfxPlayer.play("boss/boss_impact.wav", false)
	game.player.position = _inside(game.player.position, HERO_MARGIN)
	_boss.position = _inside(_boss.position, BOSS_MARGIN)

func _inside(point: Vector2, margin: float) -> Vector2:
	return position + (point - position).limit_length(radius() - margin)

func _draw() -> void:
	var r := radius()
	var alpha := clampf(_age / 0.3, 0.0, 1.0) * (1.0 - clampf(_fade / FADE_TIME, 0.0, 1.0))
	var pulse := 0.0 if GameState.reduce_motion else sin(_age * 4.0)
	EmberfallShape.arc(self, Vector2.ZERO, r + 12.0, 0.0, TAU, Color(color, 0.20 * alpha), 34.0)
	EmberfallShape.arc(self, Vector2.ZERO, r, 0.0, TAU, Color(color.lightened(0.35), 0.95 * alpha), 5.0)
	EmberfallShape.arc(self, Vector2.ZERO, r + 24.0, 0.0, TAU, Color(color, 0.6 * alpha), 3.0)
	var turn := 0.0 if GameState.reduce_motion else _age * 0.12
	for i in POSTS:
		var out := Vector2.from_angle(TAU * i / POSTS + turn)
		var tall := (15.0 if i % 2 == 0 else 9.0) + pulse * (2.0 if i % 2 == 0 else -2.0)
		EmberfallShape.rhombus(self, out * (r + 12.0), out * tall, out.orthogonal() * 6.0, Color(color.lightened(0.6), 0.95 * alpha))
