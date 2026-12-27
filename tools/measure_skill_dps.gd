extends SceneTree
## Mide el daño real de habilidades activas en escenarios fijos, para
## comparar balances antes y después de un cambio.
##
##   godot --headless --fixed-fps 60 --path . --script tools/measure_skill_dps.gd [-- --skills=daggers,shard --configs=L5,EVO --seconds=30]
##
## --fixed-fps 60 es necesario: hace que cada cuadro avance 1/60 s sin esperar
## al reloj real, así 60 s simulados tardan lo que tarde la CPU.
##
## Cada corrida arma un mundo limpio (sin mejoras permanentes, equipo ni arma
## del héroe), deja solo la habilidad medida y ubica enemigos quietos en
## posiciones fijas. Los que mueren reaparecen en su lugar, así la densidad no
## cambia. Orbes y objetos se borran para que nada sume daño ajeno.
##
## Escenarios:
##   solo   1 enemigo con vida enorme a 150 px (70 px para las armas cuerpo a
##          cuerpo): DPS bruto a un objetivo.
##   horda1 15 enemigos de 50 de vida (≈ minuto 1): daño útil y bajas.
##   horda5 35 enemigos de 130 de vida (≈ minuto 5): daño útil y bajas.
## --skills=armas mide las 14 armas de los héroes (cada una con su héroe).
##
## El daño útil no cuenta el exceso sobre la vida que le quedaba al enemigo.
##
## No altera el progreso: apaga la escritura de GameState. Aun así, la carga
## inicial lee el guardado real; conviene correrlo con APPDATA apuntando a una
## carpeta temporal.

const STAGE_ONE := {"id": &"stage_01", "type": "stage", "index": 1, "name": "MEDICIÓN", "chapter": 1, "level": 1, "gold_reward": 0, "gems_reward": 0}

## Configuraciones: niveles 1 a 5, y EVO es la evolución con su pasiva al
## máximo (es lo que exige el juego para evolucionar).
const SKILLS := ["daggers", "shard", "poison_bomb", "slash", "chain", "orbital", "boomerang", "meteor", "familiar", "fire", "blizzard"]

const SCENARIOS := [
	{"id": "solo", "count": 1, "hp": 1000000},
	{"id": "horda1", "count": 15, "hp": 50},
	{"id": "horda5", "count": 35, "hp": 130},
]

## EmberfallEnemy.Archetype.CHASER. Las clases del juego no se nombran
## directamente: este script compila antes de que existan los autoloads.
const CHASER := 0

var _state: Node
var _seconds := 30.0
var _skill_ids: Array = SKILLS.duplicate()
var _configs: Array = ["L1", "L2", "L3", "L4", "L5", "EVO"]

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			_seconds = maxf(1.0, float(arg.get_slice("=", 1)))
		elif arg.begins_with("--skills="):
			_skill_ids = Array(arg.get_slice("=", 1).split(",", false))
		elif arg.begins_with("--configs="):
			_configs = Array(arg.get_slice("=", 1).split(",", false))
	_run.call_deferred()

func _run() -> void:
	_state = root.get_node("GameState")
	_state.persistence_enabled = false
	_state.load_data({}) # perfil limpio: el resultado no depende de tu partida
	_state.reduce_motion = true # sin hit-stop: no toca Engine.time_scale
	root.size = Vector2i(390, 844) # pantalla de referencia del juego (headless arranca cuadrado)
	print("Medición de habilidades: %d s simulados por corrida, viewport %s" % [int(_seconds), str(root.get_visible_rect().size)])
	print("")
	print("%-8s %-6s %-7s %10s %8s %9s %8s" % ["habilidad", "config", "escena", "daño útil", "DPS", "bajas/min", "máx.proj"])
	var catalog: GDScript = load("res://scripts/data/ability_catalog.gd")
	if _skill_ids == ["armas"]:
		_skill_ids = catalog.WEAPON_EVOLUTIONS.keys().map(func(hero): return "arma:" + hero)
	for id in _skill_ids:
		if not SKILLS.has(id) and not catalog.is_weapon(id):
			print("Habilidad desconocida: %s" % id)
			continue
		for config in _configs:
			for scenario in SCENARIOS:
				var result: Dictionary = await _measure(id, config, scenario)
				if result.is_empty():
					return
				print("%-8s %-6s %-7s %10d %8.1f %9.1f %8d" % [id, config, scenario.id, result.damage, result.damage / _seconds, result.kills * 60.0 / _seconds, result.max_projectiles])
		print("")
	quit(0)

func _measure(id: String, config: String, scenario: Dictionary) -> Dictionary:
	seed(20261217)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1217
	_state.begin_stage(STAGE_ONE)
	if id.begins_with("arma:"):
		_state.selected_character_id = StringName(id.get_slice(":", 1))
	var world_script: GDScript = load("res://scripts/game_world.gd")
	if world_script == null or not world_script.can_instantiate():
		printerr("game_world.gd no compila; se aborta la medición.")
		quit(1)
		return {}
	var world: Node = world_script.new()
	root.add_child(world)
	# Mundo neutro: sin mejoras permanentes, equipo, arma del héroe ni eventos.
	world._run_upgrades = {}
	world._equip = {}
	world._effects = {}
	world.boss_spawned = true
	world.spawn_interval = 1.0e9
	for enemy in world.enemies.duplicate():
		enemy.queue_free()
	world.enemies.clear()
	world.skills = {id: 5 if config == "EVO" else int(config.substr(1))}
	world.passives = {}
	world.evolved.clear()
	if config == "EVO":
		var passive: String = load("res://scripts/data/ability_catalog.gd").evolution_partner(id)
		world.passives[passive] = load("res://scripts/data/ability_catalog.gd").passive_max_level(passive)
		world.evolved.append(id)
	world.skill_timers = {}
	world._refresh_powers()
	var anchors: Array[Vector2] = []
	if scenario.count == 1:
		# Las armas cuerpo a cuerpo no llegan a 150 px.
		var melee: bool = id.begins_with("arma:") and world.weapon_range(id) < 150.0
		anchors.append(Vector2(70 if melee else 150, 0))
	else:
		while anchors.size() < scenario.count:
			var at := Vector2(rng.randf_range(-170.0, 170.0), rng.randf_range(-390.0, 390.0))
			if at.length() >= 70.0:
				anchors.append(at)
	var slots: Array = []
	slots.resize(anchors.size())
	var max_projectiles := 0
	var projectile_script: Script = load("res://scripts/components/skill_projectile.gd")
	var frames := int(round(_seconds * 60.0))
	for frame in frames:
		world.player.invulnerable = 999.0
		world.player.global_position = Vector2.ZERO
		for i in anchors.size():
			var enemy = slots[i]
			if enemy == null or not is_instance_valid(enemy) or enemy.dead:
				enemy = world._spawn_enemy_at(anchors[i], CHASER)
				enemy.hp = scenario.hp
				enemy.max_hp = scenario.hp
				slots[i] = enemy
			enemy.move_speed = 0.0
			enemy.global_position = anchors[i]
		_clear_drops(world)
		await physics_frame
		var alive := 0
		for child in world.get_children():
			if child.get_script() == projectile_script and not child.is_queued_for_deletion():
				alive += 1
		max_projectiles = maxi(max_projectiles, alive)
	var result := {
		"damage": _skill_damage(world, id),
		"kills": int(world.kills),
		"max_projectiles": max_projectiles,
	}
	root.remove_child(world)
	world.free()
	_state.clear_run_snapshot_provider()
	_state.active_run = {}
	_state.current_stage_context = {}
	_state.screen = "menu"
	return result

func _skill_damage(world: Node, id: String) -> int:
	# Solo hay una habilidad en el mundo: todo el daño es suyo.
	var total := 0
	for source in world.damage_by_source:
		total += int(world.damage_by_source[source])
	return total

func _clear_drops(world: Node) -> void:
	for orb in world.orbs:
		if is_instance_valid(orb):
			orb.queue_free()
	world.orbs.clear()
	for pickup in world.pickups:
		if is_instance_valid(pickup):
			pickup.queue_free()
	world.pickups.clear()
