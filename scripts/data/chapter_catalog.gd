class_name ChapterCatalog
extends RefCounted

## The campaign: 5 chapters of 3 sub-chapters (15 stages). Every stage of a
## chapter shares its floor, its props and its enemy roster, so a new chapter
## only needs one set of art (odd/tasks/campana-5-capitulos-glaciar.md).
##
## Stage index (1-15) -> chapter 1 + (index - 1) / 3, sub-chapter 1-3.
## Enemy combat rules (archetype mix, pacing) stay in game_world; this file
## only says where each chapter is and what it looks like.

const SUBCHAPTERS := 3
const CHAPTER_COUNT := 5
const STAGE_COUNT := CHAPTER_COUNT * SUBCHAPTERS

## Base enemy strength: +15% per chapter and +5% per sub-chapter, so 1-1 is
## x1.0 and 5-3 is x1.7. Only campaign stages use it (dungeons keep theirs).
const CHAPTER_STEP := 0.15
const SUBCHAPTER_STEP := 0.05

const STAGE_NAMES := [
	"CRIPTAS DEL VACÍO", "OSARIO OLVIDADO", "TORRE OLVIDADA",
	"CAVERNAS ROTAS", "RUINAS VERDANTES", "PANTANO NEGRO",
	"FORJA DE EMBER", "BOSQUE CENIZO", "FOSA DE MAGMA",
	"CUMBRE HELADA", "BOSQUE ESCARCHADO", "RUINAS DEL GLACIAR",
	"GLACIAR ARCANO", "SANTUARIO DE ESCARCHA", "TRONO DE EMBERFALL",
]

const ENEMY_DIR := "res://assets/personajes/enemigos/"

## Per chapter:
## - floor: repeating tile; tint: flat color under it (and the whole floor
##   if the tile is missing); glow: light color in the menu diorama.
## - violet: 0-1, turns the cyan of the floor and props violet (chapter 5
##   shares the art of chapter 4).
## - decor: folder number under assets/mundo/decorados/capN/.
## - roster: enemy art per archetype folder ("chaser", "fast", "tank",
##   "shooter", "charger", "elite"), a folder with side_right/ and front/
##   walk_00..02.png. Without a roster the chapter uses the classic
##   enemigos/<archetype>/capN/ art.
## - pixel_art: draw that art with sharp (nearest) filtering.
## - boss: EmberfallBoss.Variant name.
## The glacier V2 roster (chapter 5) lives in glaciar/cap6/, the folder it
## was delivered in.
const CHAPTERS := {
	1: {
		"name": "CRIPTAS DEL VACÍO", "floor": "res://assets/mundo/suelos/cap1_criptas.png",
		"tint": Color("17232a"), "glow": Color("8a5cf0"), "decor": 1, "boss": "STANDARD",
	},
	2: {
		"name": "CAVERNAS ROTAS", "floor": "res://assets/mundo/suelos/cap2_cavernas.png",
		"tint": Color("18302d"), "glow": Color("3fd6a8"), "decor": 2, "boss": "HEAVY",
	},
	3: {
		"name": "FORJA DE EMBER", "floor": "res://assets/mundo/suelos/cap3_forja.png",
		"tint": Color("34231d"), "glow": Color("ff8a3c"), "decor": 3, "boss": "AGGRESSIVE",
	},
	4: {
		"name": "GLACIAR ETERNO", "floor": "res://assets/mundo/suelos/cap4_glaciar.png",
		"tint": Color("0a1e27"), "glow": Color("6fd8ff"), "decor": 4, "boss": "GLACIAL",
		"pixel_art": true,
		"weather": "snow",
		"roster": {
			"chaser": "glaciar/cap4/yeti/",
			"fast": "glaciar/cap4/frost sickle/",
			"tank": "glaciar/cap4/golem de hielo/",
			"shooter": "glaciar/cap4/frost sickle/",
			"charger": "glaciar/cap4/frost axe/",
			"elite": "glaciar/cap4/guardian de hielo/",
		},
	},
	5: {
		"name": "GLACIAR ARCANO", "floor": "res://assets/mundo/suelos/cap5_glaciar.png",
		"tint": Color("170f2b"), "glow": Color("b48cff"), "violet": 0.7, "decor": 5, "boss": "GLACIAL_ARCANE",
		"pixel_art": true,
		"weather": "snow",
		"roster": {
			"chaser": "glaciar/cap6/automata arcano/",
			"fast": "glaciar/cap6/ice penguin/",
			"tank": "glaciar/cap4/guardian de hielo/",
			"shooter": "glaciar/cap6/frost mage/",
			"charger": "glaciar/cap6/snowy arcane/",
			"elite": "glaciar/cap6/boss/",
		},
	},
}

## Dungeon themes: chapter numbers past the campaign that only dungeons use
## (their map data's "chapter"). Same keys as CHAPTERS, plus:
## - floor_fallback / decor_fallback: a campaign floor and decor chapter to
##   borrow while the theme's own art (floor, decor_dir) isn't there yet.
## - boss_art: the boss's picture in the menu; boss_walk: folder with its
##   side_right/ and front/ walks, used instead of its variant's poses.
## Luz has no "fast" (its chaser runs), void has no "charger" (its moth does).
## - arena: small closed map (EmberfallDungeonArena): "portals" (walls and a
##   portal per side) or "rifts" (rock ring over the void, random rifts).
## - arena_border / arena_field: decor files (no .png) lining the edge and
##   scattered over the battlefield.
## - boss_name: shown over the boss instead of its variant's name.
const THEME_LUZ := 101
const THEME_VOID := 102
const THEME_ARSENAL := 103
const DUNGEON_THEMES := {
	THEME_LUZ: {
		"name": "CATACUMBAS CARMESÍ",
		"floor": "res://assets/mundo/suelos/mazmorra_luz.png", "floor_fallback": "res://assets/mundo/suelos/cap3_forja.png",
		"decor_dir": "res://assets/mundo/decorados/luz/", "decor_fallback": 3,
		"tint": Color("2a2016"), "glow": Color("ffd36a"), "decor": 3, "boss": "STANDARD",
		"pixel_art": true,
		"boss_art": "res://assets/personajes/enemigos/luz/boss.png", "boss_walk": "res://assets/personajes/enemigos/luz/boss/", "boss_name": "Guardián del Alba",
		"arena": "portals",
		"arena_border": ["lapida", "obelisco_solar", "pilar", "brasero", "cristal"],
		"arena_field": ["calaveras", "huesos", "circulo_runico"],
		"roster": {
			"chaser": "luz/chaser/", "fast": "luz/chaser/", "tank": "luz/tank/",
			"shooter": "luz/shooter/", "charger": "luz/charger/", "elite": "luz/elite/",
		},
	},
	THEME_VOID: {
		"name": "PROFUNDIDADES DE OBSIDIANA",
		"floor": "res://assets/mundo/suelos/mazmorra_void.png", "floor_fallback": "res://assets/mundo/suelos/cap1_criptas.png",
		"decor_dir": "res://assets/mundo/decorados/void/", "decor_fallback": 1,
		"tint": Color("150e24"), "glow": Color("a05cff"), "decor": 1, "boss": "HEAVY",
		"pixel_art": true,
		"boss_art": "res://assets/personajes/enemigos/void/boss.png", "boss_walk": "res://assets/personajes/enemigos/void/boss/", "boss_name": "Ojo del Abismo",
		"arena": "rifts",
		"arena_border": ["roca_vacio", "pilar", "cristal", "lapida", "brasero"],
		"arena_field": ["calaveras", "circulo_runico"],
		"roster": {
			"chaser": "void/chaser/", "fast": "void/fast/", "tank": "void/tank/",
			"shooter": "void/shooter/", "charger": "void/fast/", "elite": "void/elite/",
		},
	},
	# Borrows the enemies of luz and the ember matriarch until it has its own.
	THEME_ARSENAL: {
		"name": "ARSENAL MALDITO",
		"floor": "res://assets/mundo/suelos/mazmorra_arsenal.png", "floor_fallback": "res://assets/mundo/suelos/cap3_forja.png",
		"decor_dir": "res://assets/mundo/decorados/arsenal/", "decor_fallback": 3,
		"tint": Color("1c1a22"), "glow": Color("ff9a4a"), "decor": 3, "boss": "AGGRESSIVE",
		"pixel_art": true,
		"boss_name": "Forjadora Maldita",
		"arena": "portals",
		"arena_border": ["pilar", "lapida", "brasero", "cristal", "roca_yunque", "roca"],
		"arena_field": ["calaveras", "armas_rotas", "huesos", "circulo_runico"],
		"roster": {
			"chaser": "luz/chaser/", "fast": "luz/chaser/", "tank": "luz/tank/",
			"shooter": "luz/shooter/", "charger": "luz/charger/", "elite": "luz/elite/",
		},
	},
}

static func chapter_of_stage(index: int) -> int:
	return clampi(1 + (maxi(index, 1) - 1) / SUBCHAPTERS, 1, CHAPTER_COUNT)

static func subchapter_of_stage(index: int) -> int:
	return (maxi(index, 1) - 1) % SUBCHAPTERS + 1

static func stage_name(index: int) -> String:
	return str(STAGE_NAMES[clampi(index, 1, STAGE_COUNT) - 1])

## "4-2": chapter 4, sub-chapter 2.
static func stage_code(index: int) -> String:
	return "%d-%d" % [chapter_of_stage(index), subchapter_of_stage(index)]

## What opens a locked stage: the one before it.
static func locked_text(index: int) -> String:
	return "Supera %s para abrirla" % stage_code(index - 1)

static func stage_difficulty(index: int) -> float:
	return 1.0 + CHAPTER_STEP * (chapter_of_stage(index) - 1) + SUBCHAPTER_STEP * (subchapter_of_stage(index) - 1)

static func info(chapter: int) -> Dictionary:
	if DUNGEON_THEMES.has(chapter):
		return DUNGEON_THEMES[chapter]
	return CHAPTERS.get(clampi(chapter, 1, CHAPTER_COUNT), CHAPTERS[1])

static func is_known(chapter: int) -> bool:
	return DUNGEON_THEMES.has(chapter) or CHAPTERS.has(chapter)

## The floor tile; a dungeon theme without its own yet borrows its fallback.
static func floor_path(chapter: int) -> String:
	var own := str(info(chapter)["floor"])
	if info(chapter).has("floor_fallback") and not ResourceLoader.exists(own):
		return str(info(chapter)["floor_fallback"])
	return own

## Folder with the props (res:// path ending in /): a theme's own when it has
## any art in it, else the campaign chapter it borrows from.
static func decor_dir(chapter: int) -> String:
	var data := info(chapter)
	if data.has("decor_dir"):
		var own := str(data["decor_dir"])
		if DirAccess.dir_exists_absolute(own) and not Array(ResourceLoader.list_directory(own)).filter(func(f: String): return f.get_extension().to_lower() == "png").is_empty():
			return own
		return "res://assets/mundo/decorados/cap%d/" % int(data.get("decor_fallback", 1))
	return "res://assets/mundo/decorados/cap%d/" % int(data["decor"])

## "portals", "rifts" or "" (the endless campaign field).
static func arena_style(chapter: int) -> String:
	return str(info(chapter).get("arena", ""))

static func arena_decor(chapter: int, key: String) -> Array:
	return Array(info(chapter).get(key, []))

static func boss_name(chapter: int) -> String:
	return str(info(chapter).get("boss_name", ""))

## A dungeon theme's one-picture boss ("" for the variant's own poses).
static func boss_walk(chapter: int) -> String:
	return str(info(chapter).get("boss_walk", ""))

static func boss_art(chapter: int) -> String:
	return str(info(chapter).get("boss_art", ""))

static func tint(chapter: int) -> Color:
	return info(chapter)["tint"]

static func glow(chapter: int) -> Color:
	return info(chapter)["glow"]

## How violet the chapter's cyan art is drawn (0 = as painted).
static func violet(chapter: int) -> float:
	return float(info(chapter).get("violet", 0.0))

static func decor_folder(chapter: int) -> int:
	return int(info(chapter)["decor"])

## Purely visual weather drawn over the chapter's maps ("" for none).
static func weather(chapter: int) -> String:
	return str(info(chapter).get("weather", ""))

static func is_pixel_art(chapter: int) -> bool:
	return bool(info(chapter).get("pixel_art", false))

## Folder (res:// path ending in /) of a chapter's own art for an archetype,
## "" when the chapter uses the classic per-archetype art.
static func roster_folder(chapter: int, archetype_folder: String) -> String:
	var roster: Dictionary = info(chapter).get("roster", {})
	if not roster.has(archetype_folder):
		return ""
	return ENEMY_DIR + str(roster[archetype_folder])

## Campaign chapters whose boss and mini-boss are the tougher ones (the
## dungeon themes, from 100 up, keep their own balance).
const HARD_FROM := 4

static func is_hard(chapter: int) -> bool:
	return chapter >= HARD_FROM and chapter < 100

static func boss_variant_name(chapter: int) -> String:
	return str(info(chapter)["boss"])
