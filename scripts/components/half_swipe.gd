extends Node2D

## Area attack of the mini-bosses from chapter 4 on: they stop, mark the half
## circle in front of them and hit everything in it. Child of the enemy, under
## its sprite; enemy.gd calls tick() instead of chasing while it is at it.

const RADIUS := 175.0
## Starts when the hero is this close.
const TRIGGER_RANGE := 150.0
const INTERVAL := 2.0
const TELEGRAPH_TIME := 0.7
const FLASH_TIME := 0.3
const COLOR := Color("b07cff")

var _clock := 0.0
var _warning := -1.0 # counts up during the warning, -1 otherwise
var _flash := 0.0
var _direction := Vector2.RIGHT

func _ready() -> void:
	z_index = -1
	EmberfallShape.set_reach(self, RADIUS + 10.0)

## True while the enemy must hold still.
func tick(enemy: EmberfallEnemy, delta: float) -> bool:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		queue_redraw()
	if _warning < 0.0:
		_clock += delta * (0.35 if enemy.freeze_timer > 0.0 else 1.0)
		var offset := enemy.target.global_position - enemy.global_position
		if _clock < INTERVAL or offset.length() > TRIGGER_RANGE:
			return false
		_clock = 0.0
		_warning = 0.0
		_direction = offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT
		SfxPlayer.play("boss/boss_telegraph.wav", false)
	_warning += delta
	queue_redraw()
	if _warning >= TELEGRAPH_TIME:
		_warning = -1.0
		_flash = FLASH_TIME
		SfxPlayer.play("boss/boss_impact.wav", false)
		if hits(enemy.target.global_position - enemy.global_position):
			enemy.target.damage(enemy.contact_damage)
	return true

func hits(offset: Vector2) -> bool:
	return offset.length() <= RADIUS and offset.dot(_direction) >= 0.0

func _draw() -> void:
	if _warning >= 0.0:
		var progress := clampf(_warning / TELEGRAPH_TIME, 0.0, 1.0)
		draw_half(self, Vector2.ZERO, _direction, RADIUS, Color(COLOR, 0.14), Color(COLOR, 0.4 + 0.5 * progress))
		draw_half(self, Vector2.ZERO, _direction, RADIUS * progress, Color(COLOR, 0.2), Color.TRANSPARENT)
	elif _flash > 0.0:
		var fade := _flash / FLASH_TIME
		draw_half(self, Vector2.ZERO, _direction, RADIUS, Color(COLOR.lightened(0.3), 0.5 * fade), Color(1, 1, 1, fade))

## Half disc around `center` on the side `direction` points to.
static func draw_half(canvas: CanvasItem, center: Vector2, direction: Vector2, radius: float, fill: Color, outline: Color) -> void:
	if radius <= 1.0:
		return
	var points := PackedVector2Array()
	for i in 33:
		points.append(center + direction.rotated(-PI / 2.0 + PI * i / 32.0) * radius)
	canvas.draw_colored_polygon(points, fill)
	if outline.a > 0.0:
		points.append(points[0])
		canvas.draw_polyline(points, outline, 3.0)
