extends Node2D
class_name EmberfallOrbitalMoon

## One orbiting sphere of Lunas Orbitales. Pure visual: OrbitalWave owns its
## position (the elliptical orbit) and its damage/cooldown. Drawn in code as
## a plain white sphere with a soft halo and a gentle pulse.

const RADIUS := 8.5
const HALO_RADIUS := 20.0
const PULSE_SPEED := 5.0
const TRAIL_POINTS := 9
## The 64×64 frame holds a ~40 px moon, so this draws it about RADIUS*2 wide.
const SPRITE_SIZE := 36.0

var evolved := false
var _time := randf() * TAU # random phase so the spheres don't pulse in sync
## Recent positions (parent space), oldest first: the fading tail.
var _trail: Array[Vector2] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	_time += delta
	if GameState.screen == "playing":
		_trail.append(position)
		if _trail.size() > TRAIL_POINTS:
			_trail.pop_front()
	queue_redraw()

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * PULSE_SPEED)
	var tint := Color(0.45, 0.95, 1.0) if evolved else Color(0.72, 0.86, 1.0)
	# Tail: shrinking, fading copies along the orbit already travelled.
	for i in _trail.size():
		var k := float(i + 1) / float(_trail.size() + 1)
		EmberfallShape.disc(self, _trail[i] - position, RADIUS * 0.8 * k, Color(tint, 0.20 * k))
	EmberfallFx.glow(self, Vector2.ZERO, HALO_RADIUS + pulse * 3.0, tint, 0.42 if evolved else 0.34)
	# Sprite moon (moons/): the art carries its own runes; Eclipse Eterno tints it cyan.
	if EmberfallVfxArt.draw_frames(self, "moons", _time, 4.0, Vector2.ZERO, Vector2.ONE * SPRITE_SIZE, Color(0.8, 1.0, 1.0) if evolved else Color.WHITE, true):
		return
	EmberfallShape.disc(self, Vector2.ZERO, RADIUS + 1.5, Color(tint, 0.6))
	EmberfallShape.disc(self, Vector2.ZERO, RADIUS, Color(0.96, 0.98, 1.0))
	# Shaded side and a highlight: reads as a small moon, not a dot.
	EmberfallShape.disc(self, Vector2(2.6, 2.2), RADIUS * 0.7, Color(0.60, 0.70, 0.92, 0.55))
	EmberfallShape.disc(self, Vector2(-2.6, -2.6), 2.0, Color(1, 1, 1, 0.95))
	# Four rune pixels blink around the moon instead of relying on a smooth sheen.
	var lit_mark := int(_time * 4.0) % 4
	for mark in 4:
		var at := Vector2.RIGHT.rotated(TAU * float(mark) / 4.0 + _time * 0.25) * (RADIUS + 3.0)
		var mark_color := Color.WHITE if mark == lit_mark else Color(tint, 0.55)
		draw_rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), mark_color)
