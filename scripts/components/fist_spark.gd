extends Node2D

## Small electric crackle on a fist as the punch lands (CharacterData.melee_spark):
## a few short jagged arcs around a white core. It stays on the hero's hand.
## Cosmetic only.

const LIFETIME := 0.18
const RESHAPE_EVERY := 0.045
const ARCS := 5

var hero: Node2D
var offset := Vector2.ZERO
var color := Color("6ad8ff")
var size := 1.0
var _age := 0.0
var _reshape := 0.0
var _arcs: Array[PackedVector2Array] = []

func _init() -> void:
	material = EmberfallFx.additive()
	z_index = 5

func _ready() -> void:
	_follow()
	_build()

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	_reshape += delta
	if _reshape >= RESHAPE_EVERY:
		_reshape = 0.0
		_build()
	_follow()
	queue_redraw()

func _follow() -> void:
	if is_instance_valid(hero):
		global_position = hero.global_position + offset

func _build() -> void:
	_arcs.clear()
	var spin := randf() * TAU
	for i in ARCS:
		var way := Vector2.from_angle(spin + TAU * float(i) / ARCS + randf_range(-0.3, 0.3))
		var length := randf_range(13.0, 20.0) * size
		var bend := way.orthogonal() * randf_range(-5.0, 5.0) * size
		_arcs.append(PackedVector2Array([way * 3.0 * size, way * length * 0.5 + bend, way * length * 0.7 - bend * 0.6, way * length]))

func _draw() -> void:
	var alpha := 1.0 - _age / LIFETIME
	EmberfallFx.glow(self, Vector2.ZERO, 13.0 * size, color, 0.55 * alpha)
	for arc in _arcs:
		EmberfallShape.strip(self, arc, Color(color, 0.9 * alpha), 3.6 * size)
		EmberfallShape.strip(self, arc, Color(1, 1, 1, alpha), 1.5 * size)
	EmberfallShape.disc(self, Vector2.ZERO, 3.5 * size * alpha, Color(1, 1, 1, alpha))
