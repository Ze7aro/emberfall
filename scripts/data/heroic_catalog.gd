class_name HeroicCatalog
extends RefCounted

## Campaña heroica: las 15 etapas de la normal con enemigos más duros y reglas
## propias. Cada capítulo tiene dos: la primera etapa usa una, la segunda la
## otra y la tercera las dos. El efecto de cada regla vive en game_world
## (_has_rule); el progreso y los premios, en GameState (tipo "heroic").

const TYPE := "heroic"
## Vida enemiga frente a la misma etapa normal (la 1-1 queda como la 4-2). La
## velocidad base es la de la normal: solo "haste" la sube.
const DIFFICULTY := 1.5
const COLOR := Color("ff6b62")

const SPAWN_INTERVAL := 0.7
## Desde la 4-1 llegan al menos al ritmo de la 5-3 normal: superar toda la
## normal no debe alcanzar para estas.
const FAST_WAVES_FROM := 10
const FAST_WAVES := 0.7
## Los tiradores disparan dos veces seguidas: segundos entre los dos tiros.
const SECOND_SHOT_DELAY := 0.25
const HARDENED_HEALTH := 1.3
const ELITE_INTERVAL := 0.5
const HEAVY_DAMAGE := 1.5
const HASTE_SPEED := 1.15
const COLD_SPEED := 0.9
const AMBUSH_BOSS_TIME := 720.0
const ESCALATION := 1.25
const FURY_CYCLE := 0.8 # 25% más ataques en el mismo tiempo

const RULES := {
	"swarm": {"name": "Enjambre", "text": "Enjambre: oleadas 30% más frecuentes"},
	"drought": {"name": "Sequía", "text": "Sequía: no caen pociones"},
	"hardened": {"name": "Endurecidos", "text": "Endurecidos: +30% de vida enemiga"},
	"guards": {"name": "Guardia", "text": "Guardia: élites el doble de seguido"},
	"heavy": {"name": "Golpes pesados", "text": "Golpes pesados: recibes 50% más de daño"},
	"haste": {"name": "Prisa", "text": "Prisa: enemigos 15% más rápidos"},
	"cold": {"name": "Frío", "text": "Frío: te mueves 10% más lento"},
	"ambush": {"name": "Emboscada", "text": "Emboscada: el jefe llega a los 12 minutos"},
	"escalation": {"name": "Escalada", "text": "Escalada: la dificultad sube 25% más rápido"},
	"fury": {"name": "Jefe furioso", "text": "Jefe furioso: ataca 25% más seguido"},
}
const CHAPTER_RULES := [["swarm", "drought"], ["hardened", "guards"], ["heavy", "haste"], ["cold", "ambush"], ["escalation", "fury"]]

## Primera victoria en cada etapa (se suma al oro de ganar) y repeticiones.
const FIRST_GOLD := 100
const FIRST_GEMS := 60
const FIRST_ESSENCE := 50
const REPEAT_ESSENCE := 25
const GOLD_MULT := 1.5

static func is_heroic(context: Dictionary) -> bool:
	return str(context.get("type", "")) == TYPE

static func rules(index: int) -> Array:
	var pair: Array = CHAPTER_RULES[ChapterCatalog.chapter_of_stage(index) - 1]
	var sub := ChapterCatalog.subchapter_of_stage(index)
	return pair if sub == ChapterCatalog.SUBCHAPTERS else [pair[sub - 1]]

## Una línea por regla, sin traducir (los Label la traducen solos).
static func rules_text(index: int) -> String:
	return "\n".join(rules(index).map(func(id: String): return RULES[id]["text"]))

static func gold_for_win(normal_gold: int) -> int:
	return int(round(normal_gold * GOLD_MULT))

## Qué abre una etapa cerrada: el capítulo en normal o la heroica anterior.
static func locked_text(index: int) -> String:
	var last := ChapterCatalog.chapter_of_stage(index) * ChapterCatalog.SUBCHAPTERS
	if not GameState.is_stage_cleared(last):
		return "Supera %s en la normal" % ChapterCatalog.stage_code(last)
	return ChapterCatalog.locked_text(index)
