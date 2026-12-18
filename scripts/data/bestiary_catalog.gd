class_name BestiaryCatalog
extends RefCounted

## Bestiary entries for the Códex, keyed like game_world records kills:
## regular enemies by archetype, élites and mini-bosses apart, and each boss
## by variant. An entry is "discovered" once it has at least one kill.
## Chapters with a roster of their own (ChapterCatalog) count each creature
## apart, whatever role it plays: "roster" is its folder under enemigos/.

const ENEMY_TEXTURE := "res://assets/personajes/enemigos/generico.png"
const BOSS_DIR := "res://assets/personajes/jefes/"

const ENTRIES := [
	{"key": "chaser", "name": "ACECHADOR", "desc": "Te persigue sin descanso. El enemigo más común.", "archetype": 0},
	{"key": "fast", "name": "CORREDOR", "desc": "Rápido y frágil: cuesta escaparle.", "archetype": 1},
	{"key": "tank", "name": "BRUTO", "desc": "Lento y resistente; casi no retrocede al golpearlo.", "archetype": 2},
	{"key": "shooter", "name": "LANZADOR", "desc": "Mantiene la distancia y dispara proyectiles.", "archetype": 3},
	{"key": "charger", "name": "EMBESTIDOR", "desc": "Se detiene, apunta y embiste en línea recta.", "archetype": 4},
	{"key": "elite", "name": "ÉLITE", "desc": "Aura dorada y mucha vida. Suelta un cofre.", "archetype": 0, "art": "elite"},
	{"key": "miniboss", "name": "MINI-JEFE", "desc": "Aura violeta, aparece a los 6 minutos. Suelta un cofre épico.", "archetype": 2, "art": "elite", "tint": Color(0.8, 0.6, 1.0)},
	{"key": "glaciar_yeti", "name": "YETI DE ESCARCHA", "desc": "Bestia del Glaciar Eterno que te persigue sin descanso.", "roster": "glaciar/cap4/yeti/"},
	{"key": "glaciar_segador", "name": "SEGADOR GÉLIDO", "desc": "Veloz con sus hoces; algunos las lanzan desde lejos.", "roster": "glaciar/cap4/frost sickle/"},
	{"key": "glaciar_golem", "name": "GÓLEM DE HIELO", "desc": "Lento y macizo: aguanta mucho castigo.", "roster": "glaciar/cap4/golem de hielo/"},
	{"key": "glaciar_hachero", "name": "HACHERO HELADO", "desc": "Apunta y embiste con el hacha por delante.", "roster": "glaciar/cap4/frost axe/"},
	{"key": "glaciar_guardian", "name": "GUARDIÁN DE HIELO", "desc": "Élite del Glaciar Eterno; en el Glaciar Arcano avanza como un muro.", "roster": "glaciar/cap4/guardian de hielo/"},
	{"key": "glaciar_automata", "name": "AUTÓMATA ARCANO", "desc": "Constructo rúnico que nunca deja de avanzar.", "roster": "glaciar/cap6/automata arcano/"},
	{"key": "glaciar_pinguino", "name": "PINGÜINO RÚNICO", "desc": "Pequeño, veloz y difícil de esquivar.", "roster": "glaciar/cap6/ice penguin/"},
	{"key": "glaciar_mago", "name": "MAGO DE ESCARCHA", "desc": "Mantiene la distancia y dispara esquirlas de hielo.", "roster": "glaciar/cap6/frost mage/"},
	{"key": "glaciar_hechicero", "name": "HECHICERO NEVADO", "desc": "Carga su báculo y embiste en línea recta.", "roster": "glaciar/cap6/snowy arcane/"},
	{"key": "glaciar_centinela", "name": "CENTINELA DEL HALO", "desc": "Élite del Glaciar Arcano, con alas de hielo y un halo rúnico.", "roster": "glaciar/cap6/boss/"},
	{"key": "boss_0", "name": "COLOSO RÚNICO", "desc": "Embiste y golpea el suelo con ondas de choque.", "boss_folder": "01_coloso_runico"},
	{"key": "boss_1", "name": "GUARDIÁN HUECO", "desc": "Barre a su alrededor y lanza abanicos de runas.", "boss_folder": "02_guardian_hueco"},
	{"key": "boss_2", "name": "MATRIARCA DE CENIZA", "desc": "Conos de fuego y zonas rúnicas que estallan.", "boss_folder": "03_matriarca_ceniza"},
	{"key": "boss_3", "name": "COLOSO DEL GLACIAR", "desc": "Barre a su alrededor y lanza abanicos de runas heladas.", "boss_folder": "04_glaciar", "boss_variant": 3},
	{"key": "boss_4", "name": "ARCHIMAGO GLACIAL", "desc": "Conos de escarcha y zonas rúnicas que estallan.", "boss_folder": "05_glaciar_arcano", "boss_variant": 4},
]

const ARCHETYPE_KEYS := ["chaser", "fast", "tank", "shooter", "charger"]

static func has(key: String) -> bool:
	for entry in ENTRIES:
		if entry["key"] == key:
			return true
	return false

## Key for a killed enemy, matching ENTRIES.
static func key_for(enemy: EmberfallEnemy) -> String:
	if enemy is EmberfallBoss:
		return "boss_%d" % (enemy as EmberfallBoss).variant
	var roster_key := _roster_key(enemy)
	if roster_key != "":
		return roster_key
	if enemy.elite_tier >= 2:
		return "miniboss"
	if enemy.elite_tier == 1:
		return "elite"
	return ARCHETYPE_KEYS[clampi(enemy.archetype, 0, ARCHETYPE_KEYS.size() - 1)]

## The roster creature an enemy is (élites and mini-bosses included), or
## "" in chapters that use the classic per-archetype art.
static func _roster_key(enemy: EmberfallEnemy) -> String:
	var chapter := int(GameState.current_stage_context.get("chapter", 1))
	var folder: String = "elite" if enemy.elite_tier > 0 else ARCHETYPE_KEYS[clampi(enemy.archetype, 0, ARCHETYPE_KEYS.size() - 1)]
	var path := ChapterCatalog.roster_folder(chapter, folder)
	if path == "":
		return ""
	for entry in ENTRIES:
		if entry.has("roster") and ChapterCatalog.ENEMY_DIR + str(entry["roster"]) == path:
			return str(entry["key"])
	return ""

static func texture(entry: Dictionary) -> Texture2D:
	if entry.has("boss_folder"):
		var path := "%s%s/idle.png" % [BOSS_DIR, entry["boss_folder"]]
		if not ResourceLoader.exists(path) and entry.has("boss_variant"):
			path = EmberfallBoss.art_folder(int(entry["boss_variant"])) + "idle.png"
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	if entry.has("roster"):
		var front := ChapterCatalog.ENEMY_DIR + str(entry["roster"]) + "front/walk_00.png"
		if ResourceLoader.exists(front):
			return load(front) as Texture2D
	# Regular enemies: their own walk art (chapter 1 pose).
	var folder := str(entry.get("art", entry["key"]))
	var frames := EmberfallEnemy.walk_frames(folder, 1)
	if not frames.is_empty():
		return frames[0]
	return load(ENEMY_TEXTURE) as Texture2D

## True when the entry shows its own art (no archetype tint needed).
static func has_own_art(entry: Dictionary) -> bool:
	if entry.has("roster"):
		return true
	return not entry.has("boss_folder") and not EmberfallEnemy.walk_frames(str(entry.get("art", entry["key"])), 1).is_empty()

static func tint(entry: Dictionary) -> Color:
	if entry.has("tint"):
		return entry["tint"]
	if entry.has("boss_variant"):
		return EmberfallBoss.art_tint(int(entry["boss_variant"]))
	if has_own_art(entry):
		return Color.WHITE
	if entry.has("archetype"):
		return EmberfallEnemy.ARCHETYPE_TINTS.get(int(entry["archetype"]), Color.WHITE)
	return Color.WHITE
