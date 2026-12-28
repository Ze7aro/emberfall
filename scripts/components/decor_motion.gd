class_name DecorMotion
extends RefCounted

## Movement for the decor pictures (assets/mundo/decorados/). By default a
## shader moves the still picture. A prop with frames of its own, in
## <folder>/anim/<name>_00.png, _01.png..., plays those instead.
## "Menos movimiento" leaves everything still.

const SHADER := preload("res://scripts/components/decor_motion.gdshader")
const FRAMES_FPS := 8.0
const MAX_FRAMES := 12

## By the start of the file name; the longest match wins.
const KINDS := {
	"brasero": {"flame": 0.022, "flame_base": 0.45, "glow": 0.18, "glow_speed": 9.0},
	"roca_llameante": {"flame": 0.022, "flame_base": 0.45, "glow": 0.2, "glow_speed": 8.0},
	"circulo_runico": {"glow": 0.35, "glow_speed": 1.8},
	"cristal": {"glow": 0.22, "glow_speed": 1.5}, # also cristales_glaciales
	"roca": {"glow": 0.28, "glow_speed": 1.4}, # lava cracks and the crystal inside
	"pilar": {"glow": 0.3, "glow_speed": 1.7},
	"lapida": {"glow": 0.28, "glow_speed": 1.6},
	"obelisco": {"glow": 0.32, "glow_speed": 1.7},
	"calaveras": {"glow": 0.22, "glow_speed": 1.4},
	"huesos": {"glow": 0.22, "glow_speed": 1.4},
	"grieta": {"glow": 0.4, "glow_speed": 2.4},
	"arbusto": {"sway": 0.05},
	"tronco": {"sway": 0.02},
}

static var _materials := {}
static var _frames := {}

static func kind(stem: String) -> String:
	var best := ""
	for key: String in KINDS:
		if stem.begins_with(key) and key.length() > best.length():
			best = key
	return best

## The moving material for a decor file, shared by every prop of its kind;
## null if it stays still and keeps its colors (`violet`: ChapterCatalog).
static func material_for(path: String, violet := 0.0) -> ShaderMaterial:
	var which := "" if GameState.reduce_motion else kind(path.get_file().get_basename())
	if which == "" and violet <= 0.0:
		return null
	var id := "%s:%.2f" % [which, violet]
	if not _materials.has(id):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		for key: String in KINDS.get(which, {}):
			material.set_shader_parameter(key, KINDS[which][key])
		material.set_shader_parameter("violet", violet)
		_materials[id] = material
	return _materials[id]

## The prop's own frames as a "move" loop, or null without at least two.
static func frames_for(path: String) -> SpriteFrames:
	if GameState.reduce_motion or path == "":
		return null
	if not _frames.has(path):
		var pictures: Array[Texture2D] = []
		var base := "%s/anim/%s" % [path.get_base_dir(), path.get_file().get_basename()]
		for i in MAX_FRAMES:
			var file := "%s_%02d.png" % [base, i]
			if not ResourceLoader.exists(file):
				break
			pictures.append(load(file))
		_frames[path] = build_frames(pictures) if pictures.size() >= 2 else null
	return _frames[path]

static func build_frames(pictures: Array[Texture2D]) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.add_animation("move")
	frames.set_animation_loop("move", true)
	frames.set_animation_speed("move", FRAMES_FPS)
	for picture in pictures:
		frames.add_frame("move", picture)
	return frames

## The picture of a prop, already moving. `seed_at` sets its beat. Frames
## of its own are drawn as painted, without `violet`.
static func sprite(tex: Texture2D, seed_at: Vector2, violet := 0.0) -> Node2D:
	var frames := frames_for(tex.resource_path)
	if frames != null:
		var animated := AnimatedSprite2D.new()
		animated.sprite_frames = frames
		animated.play("move")
		animated.frame = absi(hash(seed_at)) % frames.get_frame_count("move")
		return animated
	var still := Sprite2D.new()
	still.texture = tex
	still.material = material_for(tex.resource_path, violet)
	return still
