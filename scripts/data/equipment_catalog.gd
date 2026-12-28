class_name EquipmentCatalog
extends RefCounted

## Equipment rules: every item
## has a fixed main stat for its slot, its recipe's secondary stats (each
## rarity unlocks the next one, never swaps the others) and
## a level that scales all of them. Each item (recipe) exists in every
## rarity: 3 identical copies fuse into the next rarity in the Forge (2 for
## Épico+ -> Legendario). Items are plain dictionaries so they save as JSON:
##   {uid, id, name, equipment_type, rarity, level,
##    main: {stat, base}, subs: [{stat, base}], unique: ""}
## `base` is the value at level 1; value_at() applies the level.

const TYPES := ["weapon", "armor", "helmet", "amulet", "ring", "boots"]
const TYPE_LABELS := {
	"weapon": "ARMA", "armor": "ARMADURA", "helmet": "CASCO",
	"amulet": "AMULETO", "ring": "ANILLO", "boots": "BOTAS",
}

const RARITIES := ["common", "uncommon", "rare", "epic", "epic_plus", "legendary"]
const RARITY_LABELS := {
	"common": "COMÚN", "uncommon": "POCO COMÚN", "rare": "RARO",
	"epic": "ÉPICO", "epic_plus": "ÉPICO+", "legendary": "LEGENDARIO",
}
## Grey, green, blue, purple, magenta, gold.
const RARITY_COLORS := {
	"common": Color("9b8eaa"), "uncommon": Color("6fd36f"), "rare": Color("6be0ff"),
	"epic": Color("c58bff"), "epic_plus": Color("ff6fd2"), "legendary": Color("ffb84d"),
}
const SUB_COUNT := {"common": 0, "uncommon": 1, "rare": 2, "epic": 2, "epic_plus": 3, "legendary": 3}
## Copies of the same item and rarity needed to fuse into the next rarity.
const MERGE_COUNT := {"common": 3, "uncommon": 3, "rare": 3, "epic": 3, "epic_plus": 2}

## Level cap per rarity (gris 10, verde 20, ... legendario 60).
const MAX_LEVELS := [10, 20, 30, 40, 50, 60]
const MAX_LEVEL := 60
## Each level adds this share of the level-1 value (level 10 = x1.45,
## level 60 = x3.95).
const LEVEL_GROWTH := 0.05

const MAIN_STAT := {
	"weapon": "damage", "armor": "health", "helmet": "block",
	"amulet": "cooldown", "ring": "crit", "boots": "speed",
}

## Level-1 value per rarity (common, rare, epic, legendary). `pct` stats are
## percentages; damage is flat attack and health is half-hearts.
const STATS := {
	"damage": {"label": "Daño", "values": [3, 5, 7, 10, 13, 16], "pct": false},
	"health": {"label": "Vida", "values": [1, 1, 2, 2, 3, 4], "pct": false},
	"block": {"label": "Bloqueo", "values": [2, 3, 4, 5, 6, 7], "pct": true},
	"cooldown": {"label": "Enfriamiento", "values": [3, 4, 5, 7, 8, 10], "pct": true},
	"crit": {"label": "Crítico", "values": [3, 4, 5, 7, 8, 10], "pct": true},
	"speed": {"label": "Velocidad", "values": [4, 5, 7, 9, 11, 14], "pct": true},
	"area": {"label": "Área", "values": [4, 5, 6, 7, 8, 10], "pct": true},
	"magnet": {"label": "Imán", "values": [8, 10, 12, 14, 16, 20], "pct": true},
	"gold": {"label": "Oro", "values": [5, 6, 8, 10, 12, 15], "pct": true},
	"xp": {"label": "Experiencia", "values": [4, 5, 6, 7, 8, 10], "pct": true},
	"proj_speed": {"label": "Vel. de proyectil", "values": [5, 6, 8, 10, 12, 15], "pct": true},
	# Only from set bonuses (never rolled on an item): % on top of all damage.
	"damage_pct": {"label": "Daño", "values": [0, 0, 0, 0, 0, 0], "pct": true},
}

## Four items per slot; each one can have any rarity (the "rarity" field is
## the rarity the old pool gave it, used to convert old saves). Ids are kept
## from the old pool so saves map straight across.
const RECIPES := [
	{"id": "blade_focus", "name": "FILO ENFOCADO", "equipment_type": "weapon", "rarity": "common"},
	{"id": "sharp_claw", "name": "GARRA AFILADA", "equipment_type": "weapon", "rarity": "rare"},
	{"id": "chaos_fang", "name": "COLMILLO DEL CAOS", "equipment_type": "weapon", "rarity": "epic"},
	{"id": "ember_fury", "name": "FURIA DE EMBERFALL", "equipment_type": "weapon", "rarity": "legendary"},
	{"id": "iron_will", "name": "VOLUNTAD DE HIERRO", "equipment_type": "armor", "rarity": "common"},
	{"id": "oak_heart", "name": "CORAZÓN DE ROBLE", "equipment_type": "armor", "rarity": "rare"},
	{"id": "unbreakable_soul", "name": "ALMA INQUEBRANTABLE", "equipment_type": "armor", "rarity": "epic"},
	{"id": "abyss_aegis", "name": "ÉGIDA DEL ABISMO", "equipment_type": "armor", "rarity": "legendary"},
	{"id": "iron_helm", "name": "YELMO DE HIERRO", "equipment_type": "helmet", "rarity": "common"},
	{"id": "warded_helm", "name": "YELMO PROTEGIDO", "equipment_type": "helmet", "rarity": "rare"},
	{"id": "dragonbone_helm", "name": "YELMO DE DRAGÓN", "equipment_type": "helmet", "rarity": "epic"},
	{"id": "eclipse_crown", "name": "CORONA DEL ECLIPSE", "equipment_type": "helmet", "rarity": "legendary"},
	{"id": "ember_amulet", "name": "AMULETO DE BRASA", "equipment_type": "amulet", "rarity": "common"},
	{"id": "void_amulet", "name": "AMULETO DEL VACÍO", "equipment_type": "amulet", "rarity": "rare"},
	{"id": "soul_amulet", "name": "AMULETO DE ALMAS", "equipment_type": "amulet", "rarity": "epic"},
	{"id": "forge_heart", "name": "CORAZÓN DE LA FORJA", "equipment_type": "amulet", "rarity": "legendary"},
	{"id": "swift_ring", "name": "ANILLO VELOZ", "equipment_type": "ring", "rarity": "common"},
	{"id": "storm_ring", "name": "ANILLO TORMENTA", "equipment_type": "ring", "rarity": "rare"},
	{"id": "gale_ring", "name": "ANILLO DEL VENDAVAL", "equipment_type": "ring", "rarity": "epic"},
	{"id": "void_seal", "name": "SELLO DEL VACÍO", "equipment_type": "ring", "rarity": "legendary"},
	{"id": "swift_boots", "name": "BOTAS VELOCES", "equipment_type": "boots", "rarity": "common"},
	{"id": "wind_wings", "name": "ALAS DE VIENTO", "equipment_type": "boots", "rarity": "rare"},
	{"id": "ghost_step", "name": "PASO FANTASMA", "equipment_type": "boots", "rarity": "epic"},
	{"id": "comet_stride", "name": "PASOS DEL COMETA", "equipment_type": "boots", "rarity": "legendary"},
]

## Secondary stats of each item, in the order its rarities unlock them
## (SUB_COUNT says how many are open). Every copy of an item has the same, so
## a higher rarity only adds to what the lower one had.
const RECIPE_SUBS := {
	"blade_focus": ["area", "xp", "gold"],
	"sharp_claw": ["proj_speed", "magnet", "area"],
	"chaos_fang": ["area", "proj_speed", "xp"],
	"ember_fury": ["area", "gold", "proj_speed"],
	"iron_will": ["xp", "area", "magnet"],
	"oak_heart": ["magnet", "xp", "gold"],
	"unbreakable_soul": ["gold", "area", "xp"],
	"abyss_aegis": ["magnet", "area", "gold"],
	"iron_helm": ["xp", "gold", "magnet"],
	"warded_helm": ["magnet", "proj_speed", "xp"],
	"dragonbone_helm": ["gold", "xp", "area"],
	"eclipse_crown": ["proj_speed", "gold", "magnet"],
	"ember_amulet": ["area", "magnet", "proj_speed"],
	"void_amulet": ["xp", "area", "proj_speed"],
	"soul_amulet": ["xp", "magnet", "gold"],
	"forge_heart": ["area", "proj_speed", "xp"],
	"swift_ring": ["proj_speed", "xp", "area"],
	"storm_ring": ["proj_speed", "area", "gold"],
	"gale_ring": ["proj_speed", "magnet", "xp"],
	"void_seal": ["gold", "proj_speed", "magnet"],
	"swift_boots": ["magnet", "gold", "proj_speed"],
	"wind_wings": ["magnet", "xp", "area"],
	"ghost_step": ["gold", "magnet", "xp"],
	"comet_stride": ["gold", "proj_speed", "area"],
}

## Upgrade price from level L to L+1: gold and Esencia grow with the level
## and the rarity. Salvaging gives a base amount by rarity plus half of the
## Esencia spent upgrading the item.
const RARITY_COST_MULT := [1.0, 1.25, 1.5, 2.0, 2.5, 3.0]
const UPGRADE_GOLD := 40
const UPGRADE_ESSENCE := 4
const SALVAGE_ESSENCE := [10, 20, 40, 80, 150, 300]

## Legendary effects (game_world.gd applies them). Two legendaries with
## the same effect don't stack.
const UNIQUES := {
	"heart_drop": "Al matar, 3% de chance de soltar una poción de vida",
	"empowered": "Cada 10 s, tu próximo golpe hace el doble de daño",
	"repel_nova": "Al recibir daño, una nova empuja a los enemigos",
}
const HEART_DROP_CHANCE := 0.03
const EMPOWER_INTERVAL := 10.0
const REPEL_RADIUS := 170.0

## One set per chapter, one piece per slot (the fourth item of each slot
## has no set). 2 pieces equipped give `bonus` (stats added to the
## equipment totals); 4 pieces give `effect` (game_world.gd applies it).
## Pieces of a chapter's set are what élites and bosses drop there.
const SET_BONUS_PIECES := 2
const SET_EFFECT_PIECES := 4
const SETS := {
	"crypts": {
		"name": "CRIPTAS DEL VACÍO", "chapter": 1, "color": Color("b07cff"),
		"pieces": ["chaos_fang", "abyss_aegis", "eclipse_crown", "void_amulet", "void_seal", "ghost_step"],
		"bonus": {"crit": 10.0},
		"effect": "void_burst",
		"effect_text": "Los enemigos que matas tienen 25% de chance de estallar y dañar a los que están cerca",
	},
	"caverns": {
		"name": "CAVERNAS ROTAS", "chapter": 2, "color": Color("7fe3ff"),
		"pieces": ["blade_focus", "unbreakable_soul", "warded_helm", "soul_amulet", "gale_ring", "wind_wings"],
		"bonus": {"block": 8.0},
		"effect": "frost_touch",
		"effect_text": "Tus golpes tienen 12% de chance de congelar 1 s",
	},
	"forge": {
		"name": "FORJA DE EMBER", "chapter": 3, "color": Color("ff8a3c"),
		"pieces": ["ember_fury", "iron_will", "dragonbone_helm", "forge_heart", "storm_ring", "comet_stride"],
		"bonus": {"damage_pct": 10.0},
		"effect": "burning_touch",
		"effect_text": "Tus golpes tienen 25% de chance de quemar 3 s",
	},
}
const VOID_BURST_CHANCE := 0.25
const VOID_BURST_DAMAGE := 12
const FROST_TOUCH_CHANCE := 0.12
const FROST_TOUCH_TIME := 1.0
const BURN_TOUCH_CHANCE := 0.25
const BURN_TOUCH_TIME := 3.0
const BURN_TOUCH_DAMAGE := 4

## The set an item (or recipe id) belongs to, "" when none.
static func set_of(recipe_id: String) -> String:
	for set_id in SETS:
		if (SETS[set_id]["pieces"] as Array).has(recipe_id):
			return str(set_id)
	return ""

static func set_for_chapter(chapter: int) -> String:
	for set_id in SETS:
		if int(SETS[set_id]["chapter"]) == chapter:
			return str(set_id)
	return ""

## "+10% Crítico" for a set's 2-piece bonus.
static func set_bonus_text(set_id: String) -> String:
	var parts := PackedStringArray()
	var bonus: Dictionary = SETS.get(set_id, {}).get("bonus", {})
	for stat in bonus:
		parts.append(stat_text(str(stat), float(bonus[stat])))
	return ", ".join(parts)

## Random piece of a set (any recipe when the set is unknown).
static func random_set_piece(set_id: String) -> String:
	if not SETS.has(set_id):
		return random_recipe()
	return str((SETS[set_id]["pieces"] as Array).pick_random())

static func recipe(recipe_id: String) -> Dictionary:
	for entry in RECIPES:
		if entry["id"] == recipe_id:
			return entry
	return {}

static func recipe_for(equipment_type: String, rarity: String) -> Dictionary:
	for entry in RECIPES:
		if entry["equipment_type"] == equipment_type and entry["rarity"] == rarity:
			return entry
	return {}

## The item's own icon (assets/ui/equipment/items/<id>.png) or its slot's
## generic one while that art is missing.
static func icon(item: Dictionary) -> Texture2D:
	var path := "res://assets/ui/equipment/items/%s.png" % str(item.get("id", ""))
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/equipment/%s.png" % str(item.get("equipment_type", "armor"))
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/equipment/armor.png"
	return load(path) as Texture2D

static func max_level(rarity: String) -> int:
	return int(MAX_LEVELS[rarity_index(rarity)])

static func next_rarity(rarity: String) -> String:
	var i := rarity_index(rarity)
	return str(RARITIES[i + 1]) if i + 1 < RARITIES.size() else ""

## Copies needed to fuse this rarity; 0 when it can't go higher.
static func merge_count(rarity: String) -> int:
	return int(MERGE_COUNT.get(rarity, 0))

static func rarity_index(rarity: String) -> int:
	return maxi(0, RARITIES.find(rarity))

static func base_value(stat: String, rarity: String) -> float:
	var values: Array = STATS.get(stat, {}).get("values", [0, 0, 0, 0])
	return float(values[rarity_index(rarity)])

static func value_at(base: float, level: int, stat: String = "") -> float:
	if stat in FLAT_STATS:
		return base
	return base * (1.0 + LEVEL_GROWTH * float(clampi(level, 1, MAX_LEVEL) - 1))

## Stats that don't grow with the item's level: armor health stays at its
## rarity value (at most +2 hearts), so hearts can't pile up.
const FLAT_STATS := ["health"]

## The secondary stats `rarity` has open on a recipe, at that rarity's values.
static func subs_for(recipe_id: String, rarity: String) -> Array:
	var order: Array = RECIPE_SUBS.get(recipe_id, [])
	return order.slice(0, int(SUB_COUNT.get(rarity, 0))).map(func(stat): return {"stat": stat, "base": base_value(str(stat), rarity)})

## A fresh level-1 item from a recipe.
## `rarity` defaults to the recipe's own.
static func make_item(recipe_id: String, uid: String, rarity := "") -> Dictionary:
	var entry := recipe(recipe_id)
	if entry.is_empty():
		return {}
	if not rarity in RARITIES:
		rarity = str(entry["rarity"])
	var equipment_type := str(entry["equipment_type"])
	var main_stat := str(MAIN_STAT[equipment_type])
	var unique := ""
	if rarity == "legendary":
		unique = str(UNIQUES.keys().pick_random())
	return {
		"uid": uid, "id": recipe_id, "name": entry["name"],
		"equipment_type": equipment_type, "rarity": rarity, "level": 1,
		"main": {"stat": main_stat, "base": base_value(main_stat, rarity)},
		"subs": subs_for(recipe_id, rarity), "unique": unique,
	}

## Random recipe (any slot).
static func random_recipe() -> String:
	return str(RECIPES.pick_random()["id"])

## `item` raised to the next rarity in place: main stat and secondary stats
## move to the new rarity's values, the recipe's next secondary stat unlocks
## when the rarity has room for it, and a legendary gets its unique effect. The level is kept.
static func raise_rarity(item: Dictionary) -> void:
	var rarity := next_rarity(str(item.get("rarity", "common")))
	if rarity == "":
		return
	item["rarity"] = rarity
	var main: Dictionary = item.get("main", {})
	if not main.is_empty():
		main["base"] = base_value(str(main["stat"]), rarity)
	item["subs"] = subs_for(str(item.get("id", "")), rarity)
	if rarity == "legendary" and str(item.get("unique", "")) == "":
		item["unique"] = str(UNIQUES.keys().pick_random())

## Esencia spent upgrading `item` from level 1 to its current level.
static func essence_spent(item: Dictionary) -> int:
	var mult: float = RARITY_COST_MULT[rarity_index(str(item.get("rarity", "common")))]
	var spent := 0
	for l in range(1, int(item.get("level", 1))):
		spent += int(round(UPGRADE_ESSENCE * l * mult))
	return spent

## True for items saved before this system (single "stat"/"value").
static func is_legacy(item: Dictionary) -> bool:
	return not item.has("main")

## Old item -> new item: same uid, recipe and rarity, level 1, the slot's
## new main stat and the recipe's secondary stats.
static func convert_legacy(item: Dictionary) -> Dictionary:
	var recipe_id := str(item.get("id", ""))
	if recipe(recipe_id).is_empty():
		var rarity := str(item.get("rarity", "common"))
		recipe_id = str(recipe_for(str(item.get("equipment_type", "weapon")), rarity if rarity in RARITIES else "common").get("id", "blade_focus"))
	return make_item(recipe_id, str(item.get("uid", recipe_id)))

## Every stat on an item at its current level, as {stat: value}.
static func item_stats(item: Dictionary) -> Dictionary:
	var level := int(item.get("level", 1))
	var result := {}
	var main: Dictionary = item.get("main", {})
	if not main.is_empty():
		result[str(main["stat"])] = value_at(float(main["base"]), level, str(main["stat"]))
	for sub in item.get("subs", []):
		var stat := str(sub["stat"])
		if stat == "regen": # Old saves may still contain this removed affix.
			continue
		result[stat] = float(result.get(stat, 0.0)) + value_at(float(sub["base"]), level, stat)
	return result

## Gives saved gear its recipe's secondary stats: they used to be rolled on
## each copy, so a rarer one could lose what a common one had. Also clears
## the retired "regen". Same count and rarity values; running it again
## changes nothing.
static func fix_subs(item: Dictionary) -> void:
	var recipe_id := str(item.get("id", ""))
	if RECIPE_SUBS.has(recipe_id):
		item["subs"] = subs_for(recipe_id, str(item.get("rarity", "common")))

## "+12% Crítico", "+3 Vida".
static func stat_text(stat: String, value: float) -> String:
	var label := stat_label(stat)
	return "%s %s" % [value_text(stat, value), label]

static func stat_label(stat: String) -> String:
	return str(STATS.get(stat, {}).get("label", stat))

## Just the number: "+12%", "+3".
static func value_text(stat: String, value: float) -> String:
	var shown := roundf(value)
	var number := str(int(shown)) if is_equal_approx(shown, roundf(shown)) else "%.1f" % shown
	if bool(STATS.get(stat, {}).get("pct", false)):
		return "+%s%%" % number
	return "+" + number

## Short value for a slot tile: the main stat at its level.
static func main_short(item: Dictionary) -> String:
	var main: Dictionary = item.get("main", {})
	if main.is_empty():
		return ""
	var value := value_at(float(main["base"]), int(item.get("level", 1)), str(main["stat"]))
	var shown := int(round(value))
	return ("+%d%%" if bool(STATS.get(str(main["stat"]), {}).get("pct", false)) else "+%d") % shown

## {gold, essence} to raise `item` one level; empty at MAX_LEVEL.
static func upgrade_cost(item: Dictionary) -> Dictionary:
	var level := int(item.get("level", 1))
	if level >= max_level(str(item.get("rarity", "common"))):
		return {}
	var mult: float = RARITY_COST_MULT[rarity_index(str(item.get("rarity", "common")))]
	return {
		"gold": int(round(UPGRADE_GOLD * level * mult)),
		"essence": int(round(UPGRADE_ESSENCE * level * mult)),
	}

## Esencia returned when salvaging `item`.
static func salvage_value(item: Dictionary) -> int:
	var rarity := str(item.get("rarity", "common"))
	return int(SALVAGE_ESSENCE[rarity_index(rarity)]) + essence_spent(item) / 2

## Value of the item's main stat at its level (to compare items).
static func main_value(item: Dictionary) -> float:
	var main: Dictionary = item.get("main", {})
	if main.is_empty():
		return 0.0
	return value_at(float(main["base"]), int(item.get("level", 1)), str(main["stat"]))

## Signed difference for the compare view: "+3", "-2%", "+0.5/min".
static func delta_text(stat: String, delta: float) -> String:
	var info: Dictionary = STATS.get(stat, {})
	# Small changes (one level up) keep one decimal so they don't read "+0".
	var shown := roundf(delta) if absf(delta) >= 1.0 else snappedf(delta, 0.1)
	var number := str(int(absf(shown))) if is_equal_approx(shown, roundf(shown)) else "%.1f" % absf(shown)
	var sign := "+" if shown >= 0.0 else "-"
	if bool(info.get("pct", false)):
		return "%s%s%%" % [sign, number]
	return sign + number
