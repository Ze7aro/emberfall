extends Node2D
class_name EmberfallXPOrb

## Gems: how many blue gems it is worth (the hero's level turns that into XP,
## see game_world.collect_gem). Coins: how many, each worth 1 gold.
var value := 1
var collected := false
var is_gold := false
## A daily gem dungeon's loot: `value` gems for the profile (game_world
## credits them), drawn as the shop's gem.
var is_gems := false
## XP gem rarity: 0 normal (cyan), 1 orange (élites / random drops after the
## first élite falls, worth 6 blue ones), 2 golden (mini-boss, worth 12). Gold coins ignore it.
var tier := 0
## Set by the Imán (gems) or Imán dorado (coins) pickup: flies to the player from anywhere on the map.
var magnetized := false
## Magnet pull: starts slow and keeps accelerating, so the whole map visibly
## converges on the player and nothing is left behind however far it was.
const MAGNET_START_SPEED := 120.0
const MAGNET_ACCELERATION := 1100.0
const MAGNET_MAX_SPEED := 2600.0
var _magnet_speed := MAGNET_START_SPEED

func _init() -> void:
	z_index = -1 # On the ground, under the enemies.

func setup(amount: int, gold: bool = false, gem_tier: int = 0, gems := false) -> void:
	value = amount
	is_gems = gems and not gold
	is_gold = gold
	tier = 0 if gold or is_gems else clampi(gem_tier, 0, 2)
	material = _tier_material(tier)
	queue_redraw()

func to_snapshot() -> Dictionary:
	return {"pos": [global_position.x, global_position.y], "value": value, "gold": is_gold, "gems": is_gems, "mag": magnetized, "tier": tier}

func absorb(amount: int) -> void:
	value += amount
	queue_redraw()

func tick(player: Node2D, pickup_radius: float, delta: float) -> void:
	if collected:
		return
	var distance := global_position.distance_to(player.global_position)
	if magnetized and distance > 1.0:
		_magnet_speed = minf(MAGNET_MAX_SPEED, _magnet_speed + MAGNET_ACCELERATION * delta)
		global_position = global_position.move_toward(player.global_position, _magnet_speed * delta)
	elif distance < pickup_radius and distance > 1.0:
		global_position = global_position.move_toward(player.global_position, 320.0 * delta)
	if distance < 30.0:
		collected = true
		SfxPlayer.play("economy/pickup_gold.wav" if is_gold or is_gems else "economy/pickup_xp.wav")
		queue_free()

## Gem / coin art from assets/pickups (PLAN_FINALIZACION §6.4). The tier
## follows the orb's value, so élite drops and merged piles look richer.
const XP_SMALL := preload("res://assets/mundo/recolectables/xp_chica.png")
const XP_MEDIUM := preload("res://assets/mundo/recolectables/xp_mediana.png")
const XP_LARGE := preload("res://assets/mundo/recolectables/xp_grande.png")
const GOLD_COIN := preload("res://assets/mundo/recolectables/moneda.png")
const GOLD_STACK := preload("res://assets/mundo/recolectables/monedas.png")
const GEM := preload("res://assets/ui/icons/gem.png")

## Same gem art, recoloured by luminance so the cyan gem reads as orange or
## golden while keeping its outline and highlights.
const TIER_TINTS := [Color.WHITE, Color("ff8a1e"), Color("ffd23a")]
const RECOLOR_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	// Dark tones (outline, the large gem's haze) stay dark instead of glowing.
	vec3 col = tint.rgb * clamp(l * 1.8, 0.0, 1.0) * mix(0.3, 1.0, smoothstep(0.12, 0.42, l));
	col = mix(col, vec3(1.0, 0.97, 0.85), smoothstep(0.8, 1.0, l));
	COLOR = vec4(col, c.a);
}
"""
static var _tier_materials: Array = []

static func _tier_material(gem_tier: int) -> Material:
	if gem_tier <= 0:
		return null
	if _tier_materials.is_empty():
		var shader := Shader.new()
		shader.code = RECOLOR_SHADER
		for t in TIER_TINTS:
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("tint", t)
			_tier_materials.append(mat)
	return _tier_materials[gem_tier]

## The golden recolour, shared with the golden magnet pickup.
static func gold_material() -> Material:
	return _tier_material(2)

func _draw() -> void:
	var texture: Texture2D
	var height: float
	if is_gems:
		texture = GEM
		height = 18.0 if value > 2 else 15.0
	elif is_gold:
		# One coin on the ground is always 1 gold; more than one, a stack.
		texture = GOLD_STACK if value > 1 else GOLD_COIN
		height = 20.0 if value > 1 else 15.0
	elif value >= 6:
		texture = XP_LARGE; height = 26.0
	elif value >= 2:
		texture = XP_MEDIUM; height = 21.0
	else:
		texture = XP_SMALL; height = 16.0
	if tier > 0:
		height += 3.0 * tier
	var tex_size := texture.get_size()
	var draw_size := Vector2(height * tex_size.x / tex_size.y, height)
	draw_texture_rect(texture, Rect2(-draw_size / 2.0, draw_size), false)
