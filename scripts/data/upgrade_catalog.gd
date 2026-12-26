extends RefCounted
class_name UpgradeCatalog

## Permanent upgrades bought with gold between runs (Vampire Survivors'
## "PowerUps"), laid out as a tree of three branches (BRANCHES). "damage", "health"
## and "speed" keep their old ids and save keys so existing progress carries
## over. Effects are read in game_world.gd / player.gd via
## GameState.get_upgrade_level(id).
##
## Icons live in ICON_DIR, or are a full res:// path to art used elsewhere; a
## missing one falls back to the initial.

const ICON_DIR := "res://assets/mejoras/"
const PERMANENT_UPGRADE_COST_MULTIPLIER := 2.2

const UPGRADES := [
	{"id": "damage", "name": "Poder", "desc": "+2 de daño al ataque básico y +3% de daño total por nivel.", "icon": "dano.png", "max": 10, "base": 40, "step": 35},
	{"id": "health", "name": "Escudos", "desc": "+1 escudo al empezar la partida por nivel. Cada uno absorbe un golpe y no se recarga.", "icon": "res://assets/habilidades/iconos/evo_bastion.png", "max": 3, "base": 40, "step": 35},
	{"id": "speed", "name": "Movilidad", "desc": "+5% de velocidad de movimiento por nivel.", "icon": "velocidad_de_movimiento.png", "max": 10, "base": 40, "step": 35},
	{"id": "armor", "name": "Armadura", "desc": "+3% de probabilidad de bloquear un golpe por nivel.", "icon": "mejora_armadura.png", "max": 3, "base": 120, "step": 120},
	{"id": "regen", "name": "Regeneración", "desc": "Recuperas vida poco a poco (+½ corazón cada 30 s por nivel).", "icon": "corazon_extra_II.png", "max": 3, "base": 150, "step": 150},
	{"id": "area", "name": "Amplitud", "desc": "+5% de área de las habilidades por nivel.", "icon": "area.png", "max": 3, "base": 100, "step": 100},
	{"id": "cooldown", "name": "Enfriamiento", "desc": "-3% de tiempo entre ataques y habilidades por nivel.", "icon": "cooldown.png", "max": 3, "base": 150, "step": 150},
	{"id": "duration", "name": "Duración", "desc": "+8% de duración de efectos y estados por nivel.", "icon": "duracion.png", "max": 3, "base": 100, "step": 100},
	{"id": "amount", "name": "Cantidad", "desc": "+1 proyectil o efecto en las habilidades que disparan varios.", "icon": "proyectiles.png", "max": 1, "base": 600, "step": 0},
	{"id": "bounce", "name": "Rebote", "desc": "+1 rayo de Cadena Eléctrica y +1 rebote de Esquirla Errante por nivel.", "icon": "rebote_de_proyectiles.png", "max": 3, "base": 100, "step": 100},
	{"id": "proj_speed", "name": "Velocidad de proyectil", "desc": "+8% de velocidad de proyectiles por nivel.", "icon": "velocidad_de_proyectil.png", "max": 3, "base": 80, "step": 80},
	{"id": "crit", "name": "Probabilidad crítica", "desc": "+3% de probabilidad de crítico por nivel.", "icon": "probabilidad_de_critico.png", "max": 3, "base": 120, "step": 120},
	{"id": "crit_damage", "name": "Daño crítico", "desc": "+10% de daño de los golpes críticos por nivel.", "icon": "res://assets/habilidades/iconos/evo_estocada_letal.png", "max": 3, "base": 120, "step": 120},
	{"id": "weapon_damage", "name": "Maestría", "desc": "+5% de daño de las armas por nivel.", "icon": "res://assets/habilidades/iconos/daggers.png", "max": 3, "base": 120, "step": 120},
	{"id": "fire_damage", "name": "Fuego", "desc": "+8% de daño de fuego y quemaduras por nivel.", "icon": "res://assets/habilidades/iconos/arma_disparo_de_fuego.png", "max": 3, "base": 100, "step": 100},
	{"id": "ice_damage", "name": "Hielo", "desc": "+8% de daño de hielo por nivel.", "icon": "res://assets/habilidades/iconos/blizzard.png", "max": 3, "base": 100, "step": 100},
	{"id": "poison_damage", "name": "Veneno", "desc": "+8% de daño de veneno por nivel.", "icon": "res://assets/habilidades/iconos/poison_bomb.png", "max": 3, "base": 100, "step": 100},
	{"id": "electric_damage", "name": "Electricidad", "desc": "+8% de daño eléctrico por nivel.", "icon": "res://assets/habilidades/iconos/chain.png", "max": 3, "base": 100, "step": 100},
	{"id": "magnet", "name": "Imán de experiencia", "desc": "+20 de radio para recoger experiencia por nivel.", "icon": "area_recoleccion_experiencia.png", "max": 3, "base": 60, "step": 60},
	{"id": "magnet_gold", "name": "Imán de oro", "desc": "+20 de radio para recoger oro y gemas por nivel.", "icon": "res://assets/mundo/recolectables/iman.png", "max": 3, "base": 60, "step": 60},
	{"id": "growth", "name": "Crecimiento", "desc": "+4% de experiencia ganada por nivel.", "icon": "experiencia_ganada.png", "max": 5, "base": 100, "step": 80},
	{"id": "greed", "name": "Codicia", "desc": "+10% de oro recogido por nivel.", "icon": "probabilidad_oro.png", "max": 5, "base": 80, "step": 60},
	{"id": "luck", "name": "Suerte", "desc": "+25% de probabilidad de pociones, imanes y bombas por nivel.", "icon": "mejora_suerte.png", "max": 3, "base": 120, "step": 120},
	{"id": "boss_damage", "name": "Cazajefes", "desc": "+10% de daño a jefes y mini-jefes por nivel.", "icon": "dano_a_jefes.png", "max": 3, "base": 150, "step": 150},
	{"id": "elite_damage", "name": "Cazaélites", "desc": "+10% de daño a élites por nivel.", "icon": "res://assets/habilidades/iconos/evo_guadana_del_vacio.png", "max": 3, "base": 120, "step": 120},
	{"id": "invuln", "name": "Resguardo", "desc": "+0,15 s de invencibilidad después de recibir daño por nivel.", "icon": "invencible_tras_dano.png", "max": 3, "base": 120, "step": 120},
	{"id": "reroll", "name": "Cambiar", "desc": "+1 uso de Cambiar por partida por nivel.", "icon": "rerolls.png", "max": 3, "base": 150, "step": 150},
	{"id": "banish", "name": "Descartar", "desc": "+1 uso de Descartar por partida por nivel.", "icon": "mejora_bloqueada.png", "max": 3, "base": 150, "step": 150},
	{"id": "revival", "name": "Revivir", "desc": "Una vez por partida, al caer revives con media vida.", "icon": "revivir.png", "max": 1, "base": 2000, "step": 0},
]

## The upgrade tree: three independent branches, drawn side by side. Each
## node is [column, row, upgrades it hangs from]; it opens once all of those
## have at least one level (GameState.is_upgrade_unlocked). "sides" is the
## shape of its tiles.
const BRANCHES := [
	{"name": "DAÑO", "color": Color("e5484d"), "sides": 4, "columns": 3, "nodes": {
		"damage": [1, 0, []],
		"crit": [1, 1, ["damage"]],
		"proj_speed": [0, 2, ["crit"]], "crit_damage": [1, 2, ["crit"]], "area": [2, 2, ["crit"]],
		"bounce": [0, 3, ["proj_speed"]], "duration": [2, 3, ["area"]],
		"weapon_damage": [1, 4, ["bounce", "crit_damage", "duration"]],
		"fire_damage": [0, 5, ["weapon_damage"]], "ice_damage": [2, 5, ["weapon_damage"]],
		"poison_damage": [0, 6, ["fire_damage"]], "electric_damage": [2, 6, ["ice_damage"]],
		"elite_damage": [1, 7, ["poison_damage", "electric_damage"]],
		"boss_damage": [1, 8, ["elite_damage"]], "amount": [2, 8, ["elite_damage"]],
	}},
	{"name": "DEFENSA", "color": Color("4cc3f0"), "sides": 6, "columns": 2, "nodes": {
		"armor": [0, 0, []],
		"health": [0, 1, ["armor"]],
		"cooldown": [0, 2, ["health"]], "speed": [1, 2, ["health"]],
		"greed": [0, 3, ["cooldown"]],
		"magnet_gold": [0, 4, ["greed"]],
		"banish": [0, 5, ["magnet_gold"]],
		"reroll": [0, 6, ["banish"]],
	}},
	{"name": "CURACIÓN", "color": Color("56c46a"), "sides": 5, "columns": 2, "nodes": {
		"regen": [0.5, 0, []],
		"invuln": [0.5, 1, ["regen"]],
		"growth": [0, 2, ["invuln"]], "luck": [1, 2, ["invuln"]],
		"magnet": [0, 3, ["growth"]],
		"revival": [0.5, 4, ["magnet", "luck"]],
	}},
]

## Bumped when an upgrade splits in two. Saves (GameState.load_data) and runs
## in progress from before get the level of the old one in both halves.
const VERSION := 1
const SPLIT := {"magnet_gold": "magnet", "elite_damage": "boss_damage"}

## Upgrades that no longer exist: saves that bought them get the gold back
## (GameState.load_data).
const RETIRED := {"haste": {"max": 3, "base": 100, "step": 100}}

## The 3 upgrades that existed before the grid; GameState keeps them in
## their own variables and save keys.
const LEGACY_IDS := ["damage", "health", "speed"]

static func entry(id: String) -> Dictionary:
	for upgrade in UPGRADES:
		if upgrade["id"] == id:
			return upgrade
	return {}

static func has(id: String) -> bool:
	return not entry(id).is_empty()

## The upgrades `id` hangs from.
static func above(id: String) -> Array[String]:
	var found: Array[String] = []
	for branch: Dictionary in BRANCHES:
		if branch["nodes"].has(id):
			found.assign(branch["nodes"][id][2])
	return found

static func max_level(id: String) -> int:
	return int(entry(id).get("max", 0))

static func cost(id: String, current_level: int) -> int:
	return _cost_of(entry(id), current_level)

## Gold paid for levels `from_level`+1 to `to_level` of an upgrade that still
## exists (its max went down: the levels past it are paid back).
static func cost_between(id: String, from_level: int, to_level: int) -> int:
	var total := 0
	for i in range(maxi(0, from_level), to_level):
		total += cost(id, i)
	return total

## Gold spent on `levels` levels of a retired upgrade.
static func refund(id: String, levels: int) -> int:
	var upgrade: Dictionary = RETIRED.get(id, {})
	var total := 0
	for i in clampi(levels, 0, int(upgrade.get("max", 0))):
		total += _cost_of(upgrade, i)
	return total

static func _cost_of(upgrade: Dictionary, current_level: int) -> int:
	var base_cost := int(upgrade.get("base", 0)) + int(upgrade.get("step", 0)) * current_level
	return int(round(float(base_cost) * PERMANENT_UPGRADE_COST_MULTIPLIER))

static func icon(id: String) -> Texture2D:
	var path := str(entry(id).get("icon", ""))
	if not path.begins_with("res://"):
		path = ICON_DIR + path
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null
