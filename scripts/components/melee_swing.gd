extends Node2D
class_name EmberfallMeleeSwing

## One blow of a melee weapon. It stays next to the hero (nothing flies out):
## a short windup while the attack pose raises the weapon, then the hit and
## the slash art, which fades in place. The damage is game_world's job.

const ART_TIME := 0.25
const ART_SIZE := 256.0
## Where the art sits, as a share of the reach, and how much of it it covers.
const ART_DISTANCE := 0.6
const ART_COVER := 1.5

var game_ref: Node
var hero: CharacterData
var target: EmberfallEnemy
var direction := Vector2.RIGHT
var reach := 110.0
var shot := {}
var frame_names: PackedStringArray = []
var evolved := false

var _elapsed := 0.0
var _landed := false
var _sprite: Sprite2D
var _textures: Array[Texture2D] = []

func _ready() -> void:
	z_index = 2
	for frame_name in frame_names:
		_textures.append(load("%s/%s/%s" % [EmberfallProjectile.SPRITE_DIR, hero.attack_sprite_folder, frame_name]))
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.visible = false
	add_child(_sprite)
	_follow_hero()

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_elapsed += delta
	_follow_hero()
	if not _landed and _elapsed >= CharacterAnimations.MELEE_WINDUP:
		_land()
	if _landed:
		_update_art((_elapsed - CharacterAnimations.MELEE_WINDUP) / ART_TIME)

func _follow_hero() -> void:
	if is_instance_valid(game_ref) and is_instance_valid(game_ref.player):
		global_position = game_ref.player.global_position

func _land() -> void:
	_landed = true
	# The enemy kept moving during the windup.
	if is_instance_valid(target) and not target.dead:
		direction = global_position.direction_to(target.global_position)
	_sprite.visible = not _textures.is_empty()
	_sprite.position = direction * reach * ART_DISTANCE
	if hero.melee_art_turns:
		_sprite.rotation = direction.angle() + deg_to_rad(hero.melee_art_angle)
	game_ref._land_melee_swing(shot, direction)

func _update_art(progress: float) -> void:
	if progress >= 1.0:
		queue_free()
		return
	if _textures.is_empty():
		return
	_sprite.texture = _textures[mini(int(progress * 2.0 * _textures.size()), _textures.size() - 1)]
	_sprite.scale = Vector2.ONE * (reach * ART_COVER * hero.melee_art_scale / ART_SIZE) * lerpf(0.8, 1.1, progress)
	_sprite.modulate = Color(1.3, 1.12, 0.65) if evolved else Color.WHITE
	_sprite.modulate.a = 1.0 - maxf(0.0, progress - 0.5) * 2.0
