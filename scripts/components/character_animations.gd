class_name CharacterAnimations
extends RefCounted

## Builds a SpriteFrames from one of the emberfall_sprites_2d_simple folders:
## walk_right/walk_left (3 frames, or 4 when walk_*_03 exists, looping) and
## attack (2 frames, one-shot). attack_02 is the same attack with
## the other hand and becomes "attack_b"; attack_03 is its muzzle flash.
## Idle just reuses the first walk frame of whichever way the player last
## faced, per the pack's own README.
## Optional views: walk_front (towards the camera) and walk_back (away from
## it), 3 frames each, and attack_front / attack_back, 2 frames each. Without
## them the hero keeps the side ones. The second hand is the same picture
## mirrored.
const BASE_DIR := "res://assets/personajes/heroes"
const WALK_FPS := 7.0
const ATTACK_FPS := 9.0
const ATTACK_TIME := 2.0 / ATTACK_FPS
## A swing: weapon raised, then the blow, held long enough to be seen. The
## damage lands when the second frame starts.
const MELEE_WINDUP := 0.1
const MELEE_TIME := 0.35
## A shot of a pair: muzzle flash first, since the bullet leaves right away.
const GUN_TIME := 0.2

## Most of the pack names its walk frames opposite to the way the character
## faces (walk_left looks right). These are the frames whose name is right,
## checked by eye.
const FRAMES_NAMED_AS_DRAWN := {
	"variante_05_arco (Sylven)": [0, 1, 2],
	"variante_08_espadon_dos_manos (Kaelgor)": [0, 1, 2],
	"variante_09_dos_hachas (Torvak)": [1, 2],
	"variante_10_escudo_y_espada (Theron)": [0, 1, 2],
	"variante_11_dos_pistolas (Cinder)": [0, 1, 2, 3],
	"variante_14_dos_espadas (Darven)": [0, 1, 2],
}

## The file whose drawing faces `dir` ("left" or "right") in walk frame `index`.
static func walk_frame_path(folder: String, dir: String, index: int) -> String:
	var source := dir
	if not (FRAMES_NAMED_AS_DRAWN.get(folder, []) as Array).has(index):
		source = "left" if dir == "right" else "right"
	return "%s/%s/walk_%s_%02d.png" % [BASE_DIR, folder, source, index]

static func build_sprite_frames(folder: String, melee := false, paired := false) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var base := "%s/%s" % [BASE_DIR, folder]

	for dir in ["right", "left"]:
		var anim := "walk_%s" % dir
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.set_animation_speed(anim, WALK_FPS)
		for i in 3:
			frames.add_frame(anim, load(walk_frame_path(folder, dir, i)))
		var extra := walk_frame_path(folder, dir, 3)
		if ResourceLoader.exists(extra):
			frames.add_frame(anim, load(extra))

	_add_attack(frames, "attack", base, 0, melee, paired, 1)
	if ResourceLoader.exists("%s/attack_02.png" % base):
		# Raiken's guard already has the other fist loaded, so it opens both punches.
		_add_attack(frames, "attack_b", base, 0 if melee else 2, melee, paired, 2 if melee else 3)

	for view in ["front", "back"]:
		_add_view(frames, base, view, melee, paired)

	for dir in ["right", "left"]:
		var idle := "idle_%s" % dir
		frames.add_animation(idle)
		frames.set_animation_loop(idle, false)
		frames.add_frame(idle, frames.get_frame_texture("walk_%s" % dir, 0))
	return frames

static func _add_view(frames: SpriteFrames, base: String, view: String, melee: bool, paired: bool) -> void:
	if ResourceLoader.exists("%s/walk_%s_02.png" % [base, view]):
		var walk: Array[Texture2D] = []
		for i in 3:
			walk.append(load("%s/walk_%s_%02d.png" % [base, view, i]))
		add_walk_view(frames, view, walk)
	if ResourceLoader.exists("%s/attack_%s_01.png" % [base, view]):
		_add_attack(frames, "attack_%s" % view, base, 0, melee, paired, 1)

## walk_<view> goes step, feet together, other step, feet together; standing
## is the feet-together frame.
static func add_walk_view(frames: SpriteFrames, view: String, walk: Array[Texture2D]) -> void:
	var anim := "walk_%s" % view
	frames.add_animation(anim)
	frames.set_animation_loop(anim, true)
	frames.set_animation_speed(anim, WALK_FPS)
	for i in [0, 1, 2, 1]:
		frames.add_frame(anim, walk[i])
	var idle := "idle_%s" % view
	frames.add_animation(idle)
	frames.set_animation_loop(idle, false)
	frames.add_frame(idle, walk[1])

## "side", "front" (down) or "back" (up): how someone going `way` is seen.
## Near the diagonals it keeps `current`, so it doesn't flicker, unless that
## would show them walking backwards.
static func view_towards(way: Vector2, current := "side") -> String:
	var ax := absf(way.x)
	var ay := absf(way.y)
	if ax > ay * 1.2:
		return "side"
	var vertical := "front" if way.y > 0.0 else "back"
	if ay > ax * 1.2:
		return vertical
	return vertical if current == vertical else "side"

static func _add_attack(frames: SpriteFrames, anim: String, base: String, ready_index: int, melee: bool, paired: bool, hit_index: int) -> void:
	frames.add_animation(anim)
	frames.set_animation_loop(anim, false)
	frames.set_animation_speed(anim, 1.0 if melee or paired else ATTACK_FPS)
	var ready_pose: Texture2D = load("%s/%s_%02d.png" % [base, anim.trim_suffix("_b"), ready_index])
	var hit_pose: Texture2D = load("%s/%s_%02d.png" % [base, anim.trim_suffix("_b"), hit_index])
	if paired and not melee:
		frames.add_frame(anim, hit_pose, GUN_TIME * 0.5)
		frames.add_frame(anim, ready_pose, GUN_TIME * 0.5)
	else:
		frames.add_frame(anim, ready_pose, MELEE_WINDUP if melee else 1.0)
		frames.add_frame(anim, hit_pose, MELEE_TIME - MELEE_WINDUP if melee else 1.0)
