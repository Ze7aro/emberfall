extends RefCounted
## Partida tutorial: cinco minutos con el primer héroe, guiados hasta su
## evolución (arma al máximo + su pasiva al máximo), que sirve de referencia
## para todas las demás. Es gratis, igual para todos (sin equipo ni mejoras
## permanentes) y solo premia la primera victoria.

const HERO := &"variante_01"
const MAP := {"id": &"tutorial", "type": "tutorial", "index": 0, "name": "TUTORIAL", "chapter": 1, "gold_reward": 0, "gems_reward": 0}
const BOSS_TIME := 285.0
const EVENTS := [
	{"time": 120.0, "type": "ring"},
	{"time": 225.0, "type": "miniboss"},
]
## A level at least this often (seconds), so the evolution always arrives.
const LEVEL_EVERY := 17.0
const DIFFICULTY := 0.6
const REVIVES := 2

static func is_tutorial(context: Dictionary) -> bool:
	return str(context.get("type", "")) == "tutorial"

static func weapon() -> String:
	return AbilityCatalog.weapon_id(HERO)

static func partner() -> String:
	return AbilityCatalog.evolution_partner(weapon())

## Lowest level the hero should have by now.
static func level_floor(elapsed: float) -> int:
	return 1 + int(minf(elapsed, BOSS_TIME) / LEVEL_EVERY)

## What to pick next to evolve: the evolution once it is ready, else whichever
## of the two pieces is behind; "" when it already evolved.
static func next_piece(world: Node) -> String:
	if world.is_evolved(weapon()):
		return ""
	if world.can_evolve(weapon()):
		return AbilityCatalog.evolution_option(weapon())
	var arm: int = world.skill_level(weapon())
	var passive: int = world.passive_level(partner())
	var arm_full := arm >= AbilityCatalog.MAX_LEVEL
	var passive_full := passive >= AbilityCatalog.passive_max_level(partner())
	return weapon() if passive_full or (not arm_full and arm <= passive) else partner()

## The advice on screen for this moment of the run.
static func step_text(world: Node) -> String:
	if world.boss_spawned:
		return "¡El jefe! Sal de las zonas rojas:\nun golpe de área quita un corazón, o medio si lo bloqueas."
	if world.is_evolved(weapon()):
		return "¡Evolucionaste! Todas funcionan igual: un arma o activa\nal máximo más su pasiva al máximo."
	if world.elapsed < 8.0:
		return "Toca y arrastra en cualquier parte para moverte.\nTu héroe ataca solo."
	if world.level <= 1:
		return "Recoge las gemas de los enemigos para subir de nivel."
	return "Para evolucionar tu arma: %s %d/%d y %s %d/%d" % [
		AbilityCatalog.display_name(weapon()), world.skill_level(weapon()), AbilityCatalog.MAX_LEVEL,
		AbilityCatalog.display_name(partner()), world.passive_level(partner()), AbilityCatalog.passive_max_level(partner())]
