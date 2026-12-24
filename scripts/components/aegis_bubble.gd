extends Node2D
class_name EmberfallAegisBubble

## Égida Rúnica and the mages' own shield: an open, slightly oval shield
## (gap at the bottom, its two lower tips straightened) around the hero. Its
## colour is the hits it still absorbs: 3 or more red, 2 blue, 1 green.
## Égida holds up to 2 charges (Bastión 3) and a mage's shield 1 more, so a
## mage with Bastión can reach 4, still red. Losing a charge flashes it;
## losing the last one breaks it into pieces. game_world owns the charges
## (shield_charges()); this only draws them.

const ART_DIR := "res://assets/habilidades/efectos/aegis/emberfall_escudo_puntas/escudo/"
const SHADER := preload(ART_DIR + "shield.gdshader")
const SHIELD_TEXTURE := preload(ART_DIR + "shield_00.webp")
const HIT_TEXTURE := preload(ART_DIR + "shield_01.webp")
## The shield fills its 192 px frame.
const ART_SIZE := 192.0
## Same size on screen as the old bubble.
const RADIUS := 46.0
## Hue per charges left (the art's own values).
const HUES := {3: 0.99, 2: 0.61, 1: 0.34}
const FLASH_START := 0.55
const FLASH_TIME := 0.12
const BREAK_TIME := 0.3

var game_ref: Node
## Set by game_world (Bastión); the colour already says the charges.
var evolved := false
var sprite: Sprite2D
var shield_material: ShaderMaterial
var _last_charges := 0
var _flash := 0.0
## 0..1 while breaking, -1 otherwise.
var _break := -1.0
## Eases the shield in when a charge comes back.
var _shown := 0.0

func _init() -> void:
	position = Vector2(0, -6)

func _ready() -> void:
	shield_material = ShaderMaterial.new()
	shield_material.shader = SHADER
	shield_material.set_shader_parameter("hit_tex", HIT_TEXTURE)
	sprite = Sprite2D.new()
	sprite.texture = SHIELD_TEXTURE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.material = shield_material
	add_child(sprite)
	_last_charges = _charges()
	_shown = 1.0 if _last_charges > 0 else 0.0
	_apply()

func _charges() -> int:
	return int(game_ref.shield_charges()) if is_instance_valid(game_ref) else 0

func _process(delta: float) -> void:
	var now := _charges()
	if now < _last_charges:
		if now > 0:
			_flash = FLASH_START
		else:
			_break = 0.0
	elif now > 0 and _last_charges == 0:
		_break = -1.0
		_shown = 0.0
	_last_charges = now
	_flash = move_toward(_flash, 0.0, delta * FLASH_START / FLASH_TIME)
	if _break >= 0.0:
		_break += delta / BREAK_TIME
		if _break >= 1.0:
			_break = -1.0
	if now > 0:
		_shown = move_toward(_shown, 1.0, delta * 4.0)
	_apply()

func _apply() -> void:
	var breaking := _break >= 0.0
	sprite.visible = _last_charges > 0 or breaking
	if not sprite.visible:
		return
	# Breaking only happens from the last charge: it breaks green.
	shield_material.set_shader_parameter("state_hue", HUES[clampi(_last_charges, 1, 3)])
	shield_material.set_shader_parameter("flash", _flash)
	shield_material.set_shader_parameter("break_progress", _break if breaking else 0.0)
	var grow := 1.0 if breaking else 0.85 + 0.15 * _shown
	sprite.scale = Vector2.ONE * RADIUS * 2.06 / ART_SIZE * grow
