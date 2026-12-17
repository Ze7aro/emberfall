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
		"tint": Color("0a1e27"), "glow": Color("9fb8ff"), "decor": 5, "boss": "GLACIAL_ARCANE",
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

static func chapter_of_stage(index: int) -> int:
	return clampi(1 + (maxi(index, 1) - 1) / SUBCHAPTERS, 1, CHAPTER_COUNT)

static func subchapter_of_stage(index: int) -> int:
	return (maxi(index, 1) - 1) % SUBCHAPTERS + 1

static func stage_name(index: int) -> String:
	return str(STAGE_NAMES[clampi(index, 1, STAGE_COUNT) - 1])

static func stage_difficulty(index: int) -> float:
	return 1.0 + CHAPTER_STEP * (chapter_of_stage(index) - 1) + SUBCHAPTER_STEP * (subchapter_of_stage(index) - 1)

static func info(chapter: int) -> Dictionary:
	return CHAPTERS.get(clampi(chapter, 1, CHAPTER_COUNT), CHAPTERS[1])

static func floor_path(chapter: int) -> String:
	return str(info(chapter)["floor"])

static func tint(chapter: int) -> Color:
	return info(chapter)["tint"]

static func glow(chapter: int) -> Color:
	return info(chapter)["glow"]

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

static func boss_variant_name(chapter: int) -> String:
	return str(info(chapter)["boss"])
