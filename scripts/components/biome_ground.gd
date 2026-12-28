class_name EmberfallBiomeGround
extends Node2D

## Infinite map: the floor is one repeating sprite that follows the player,
## snapped to the tile so the pattern never slides. Decor is generated per
## chunk around the player (same chunk, same decor) and dropped behind.
## Each chapter's tile, flat color under it and decor folder come from
## ChapterCatalog. Every tile tiles on its own edges (no mirroring).

const FLOOR_TILE_WORLD := 420.0 # on-screen height of one tile
const FLOOR_VIEW_HALF := Vector2(700.0, 900.0) # covers a 390x844 screen plus shake and margin
const FLOOR_SHADE := Color(0.82, 0.82, 0.86)
## Turns the cyan of a borrowed tile violet (ChapterCatalog.violet).
const FLOOR_VIOLET_SHADER := "shader_type canvas_item;
uniform float violet = 0.0;
void fragment() {
	COLOR.rg = mix(COLOR.rg, COLOR.gr, violet);
	COLOR.rgb *= 1.0 + 0.5 * violet; // violet reads darker than cyan
}"
## Decor is every PNG in assets/mundo/decorados/capN/, so variants like
## roca_2 or roca_llameante just work. Solid props block the player and
## enemies (matched by the start of the file name, so roca_llameante counts
## as roca); the radius is a share of the drawn size, at the base of the
## prop. Flat or open ones (huesos, circulo_runico, fragmentos_hielo,
## arbusto_congelado, arco_ruinas) are walked over. DecorMotion moves them.
const DECOR_SOLID := {
	"pilar": 0.26, "calaveras": 0.3, "cristal": 0.3, "lapida": 0.28, "brasero": 0.28, "roca": 0.36,
	"obelisco": 0.26, "tronco": 0.22,
}
## A chapter without its own props borrows these neutral ones from chapter 1.
const DECOR_FALLBACK := {2: ["roca", "cristal", "huesos", "circulo_runico"], 3: ["roca", "huesos", "calaveras", "circulo_runico"]}
const DECOR_DIR := "res://assets/mundo/decorados/cap%d/"
const DECOR_CHUNK := 700.0
const DECOR_PER_CHUNK := 5
const DECOR_SIZE := 54.0

var _chapter := 1
var _floor_bg: ColorRect
var _floor_sprite: Sprite2D
var _floor_period := Vector2.ZERO
var _decor_textures: Array = [] # [name, Texture2D]
var _decor_chunks := {} # Vector2i -> Array[Node2D]

func setup(chapter: int) -> void:
	_chapter = chapter
	_floor_bg = ColorRect.new()
	_floor_bg.color = ChapterCatalog.tint(_chapter)
	_floor_bg.size = FLOOR_VIEW_HALF * 2.0
	_floor_bg.z_index = -100
	_floor_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_floor_bg)
	var floor_path := ChapterCatalog.floor_path(_chapter)
	if ResourceLoader.exists(floor_path):
		var tile := load(floor_path) as Texture2D
		_floor_sprite = Sprite2D.new()
		_floor_sprite.texture = tile
		_floor_sprite.centered = false
		_floor_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_floor_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var k := FLOOR_TILE_WORLD / float(tile.get_height())
		_floor_sprite.scale = Vector2(k, k)
		# One full period of the pattern, in world units.
		_floor_period = tile.get_size() * k
		var cells := (FLOOR_VIEW_HALF * 2.0 / _floor_period).ceil() + Vector2.ONE
		_floor_sprite.region_enabled = true
		_floor_sprite.region_rect = Rect2(Vector2.ZERO, cells * _floor_period / k)
		_floor_sprite.modulate = FLOOR_SHADE
		_floor_sprite.z_index = -99
		if ChapterCatalog.violet(_chapter) > 0.0:
			var material := ShaderMaterial.new()
			material.shader = Shader.new()
			material.shader.code = FLOOR_VIOLET_SHADER
			material.set_shader_parameter("violet", ChapterCatalog.violet(_chapter))
			_floor_sprite.material = material
		add_child(_floor_sprite)
	if ChapterCatalog.arena_style(_chapter) == "":
		_decor_textures = _load_decor_textures(_chapter)
	follow(Vector2.ZERO)

## Called every frame: keeps the floor under the camera and decor around it.
func follow(center: Vector2) -> void:
	if _floor_bg:
		_floor_bg.position = center - FLOOR_VIEW_HALF
	if _floor_sprite and _floor_period != Vector2.ZERO:
		var corner := center - FLOOR_VIEW_HALF
		_floor_sprite.position = (corner / _floor_period).floor() * _floor_period
	_update_decor_chunks(center)

func _load_decor_textures(chapter: int) -> Array:
	var found: Array = []
	var folder := ChapterCatalog.decor_dir(chapter)
	if DirAccess.dir_exists_absolute(folder):
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension().to_lower() == "png":
				found.append([decor_kind(file.get_basename()), load(folder + file)])
	if found.is_empty():
		for decor_name: String in DECOR_FALLBACK.get(chapter, []):
			var path := (DECOR_DIR % 1) + decor_name + ".png"
			if ResourceLoader.exists(path):
				found.append([decor_name, load(path)])
	return found

## "roca_llameante" -> "roca": the solid kind a decor file belongs to, or
## its own name when it isn't solid.
static func decor_kind(file_stem: String) -> String:
	for kind: String in DECOR_SOLID.keys():
		if file_stem.begins_with(kind):
			return kind
	return file_stem

func _update_decor_chunks(center: Vector2) -> void:
	if _decor_textures.is_empty():
		return
	var here := Vector2i((center / DECOR_CHUNK).floor())
	var wanted := {}
	for dx in range(-1, 2):
		for dy in range(-2, 3):
			wanted[here + Vector2i(dx, dy)] = true
	for chunk: Vector2i in _decor_chunks.keys():
		if not wanted.has(chunk):
			for prop: Node2D in _decor_chunks[chunk]:
				if is_instance_valid(prop):
					prop.queue_free()
			_decor_chunks.erase(chunk)
	for chunk: Vector2i in wanted.keys():
		if not _decor_chunks.has(chunk):
			_decor_chunks[chunk] = _spawn_decor_chunk(chunk)

## Same chunk always gets the same decor (seeded by chunk and chapter).
func _spawn_decor_chunk(chunk: Vector2i) -> Array[Node2D]:
	var made: Array[Node2D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(chunk.x, chunk.y, _chapter))
	for i in DECOR_PER_CHUNK:
		var at := (Vector2(chunk) + Vector2(rng.randf(), rng.randf())) * DECOR_CHUNK
		var pick: Array = _decor_textures[rng.randi() % _decor_textures.size()]
		var size := DECOR_SIZE * rng.randf_range(0.8, 1.15)
		var flip := rng.randf() < 0.5
		if at.length() < 160.0:
			continue # keep the starting spot clear
		made.append_array(place_decor(at, str(pick[0]), pick[1], size, flip))
	return made

## One prop: its picture (longest side `size`) and, for a solid kind, a
## circle at its base that the hero and enemies bump into.
func place_decor(at: Vector2, decor_name: String, tex: Texture2D, size: float, flip: bool) -> Array[Node2D]:
	var made: Array[Node2D] = []
	var decor := DecorMotion.sprite(tex, at, ChapterCatalog.violet(_chapter))
	decor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k := size / float(maxi(tex.get_width(), tex.get_height()))
	decor.scale = Vector2(k * (-1.0 if flip else 1.0), k)
	decor.position = at
	decor.modulate = Color(0.78, 0.78, 0.84)
	decor.z_index = -98
	add_child(decor)
	made.append(decor)
	if DECOR_SOLID.has(decor_name):
		var drawn := tex.get_size() * absf(k)
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = maxf(drawn.x, drawn.y) * float(DECOR_SOLID[decor_name])
		shape.shape = circle
		body.add_child(shape)
		# At the base of the prop, where it meets the floor.
		body.position = at + Vector2(0, drawn.y * 0.5 - circle.radius * 0.8)
		add_child(body)
		made.append(body)
	return made
