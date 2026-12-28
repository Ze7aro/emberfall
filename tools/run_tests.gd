extends SceneTree
## Pruebas automáticas de las reglas que no se ven a simple vista: energía,
## tienda, misiones, mejoras e idioma.
##
##   godot --headless --path . --script tools/run_tests.gd
##
## Para repartirlas en varios procesos a la vez: `-- --part=1/4` … `4/4`.
##
## Sale con código 0 si pasan todas. No altera el progreso: lo primero que hace
## es apagar la escritura a disco de GameState (persistence_enabled) y vaciar el
## perfil en memoria.

var _state: Node
var _clock: Node
var _passed := 0
var _failed: Array[String] = []
var _current := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_state = root.get_node("GameState")
	_clock = root.get_node("GameClock")
	_state.persistence_enabled = false
	_state.load_data({}) # perfil limpio: el resultado no depende de tu partida
	var tests: Array[String] = ["energy", "store_catalogue", "store_purchases", "ad_offers", "ofertas_gratis_diarias", "toque_en_casillero", "cantidad_visible", "missions", "upgrades", "upgrade_tree", "mejoras_divididas", "translation", "language_setting",
			"run_snapshot_contract", "run_resume_world", "run_resume_level_up_and_boss", "run_end_settles_once", "run_forfeit",
			"campaign_chapters", "chapter_art", "campaign_save_progress", "frasco_toxico", "eclipse_eterno", "evolution_pairs", "tajo_sombrio", "cadena_electrica", "iman_dorado", "debug_swap", "cofre_bonos", "runas", "objeto_vencido", "autoguardado", "enemigos_cercanos", "areas_superpuestas", "meteoro_en_el_suelo", "familiar_apunta", "enfriamiento", "experiencia", "gema_dorada", "experiencia_guardada", "amplitud_sin_ataque_basico", "oro_por_moneda", "escudo_de_magos", "habilidades_de_la_partida", "evoluciones_de_armas", "golpe_cuerpo_a_cuerpo", "dos_pistolas", "dos_punos", "rayo_del_puno", "tope_de_bloqueo", "tope_de_corazones", "pista_de_evolucion", "estadisticas_del_hud", "inicio_en_ultimo_mapa", "mapa_de_campana", "heroica_progreso", "heroica_premios", "heroica_reglas", "heroica_guardada", "heroica_dos_tiros", "heroica_pantallas", "pocion_medio_corazon", "circulo_de_meteoro", "escudo_por_cargas", "aura_en_los_pies", "baules_x10", "esencia", "paquetes_de_gemas", "reloj_de_arena", "reloj_en_partida", "reloj_por_anuncio", "regalo_diario", "reloj_confiable", "reloj_adelantado", "mazmorras_diarias", "botin_de_mazmorra", "tema_de_mazmorra", "reloj_misma_recompensa", "arena_de_catacumbas", "arena_de_obsidiana", "volumen_de_audio", "miran_hacia_donde_caminan", "vistas_de_frente_y_espalda", "gira_antes_de_disparar", "decorados_con_vida", "anillo_del_jefe", "jefes_mas_duros", "jefes_con_sus_ajustes", "jefes_del_glaciar", "jefe_pelea_solo", "nieve_debajo_de_los_menus", "guardado_fallido", "guardado_firmado", "guardado_sin_perder_datos", "guardado_en_combate", "compra_solo_con_guardado", "compras_trabadas", "precarga_del_capitulo", "nube_perfil", "nube_compras", "nube_sincroniza", "nube_elige", "nube_copias_raras", "rareza_solo_suma", "dano_de_area", "mejoras_nuevas", "arbol_reiniciado", "tutorial", "arsenal_maldito", "medidor_de_rendimiento", "tope_de_enemigos", "calidad_grafica"]
	# Una prueba que no está en la lista nunca corre: que se note.
	for method in get_script().get_script_method_list():
		var id := str(method["name"]).trim_prefix("_test_")
		if str(method["name"]).begins_with("_test_") and id not in tests and (method["args"] as Array).is_empty():
			_failed.append("sin registrar en la lista: %s" % id)
	var part := _part()
	for index in tests.size():
		if index % part.y != part.x:
			continue
		var test := tests[index]
		_current = test
		await call("_test_" + test)
	print("")
	print("%d comprobaciones correctas, %d fallidas." % [_passed, _failed.size()])
	for line in _failed:
		print("  FALLA  " + line)
	quit(0 if _failed.is_empty() else 1)

## "--part=2/4" -> (1, 4): run only every 4th test, starting at the second.
func _part() -> Vector2i:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			var pieces := arg.trim_prefix("--part=").split("/")
			var count := maxi(1, int(pieces[1]) if pieces.size() > 1 else 1)
			return Vector2i(clampi(int(pieces[0]) - 1, 0, count - 1), count)
	return Vector2i(0, 1)

func _expect(condition: bool, what: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed.append("%s: %s" % [_current, what])

# --- Energía -------------------------------------------------------------------

func _test_energy() -> void:
	_state.energy = _state.MAX_ENERGY
	_expect(_state.can_start(), "con energía llena se puede jugar")
	_expect(_state.start_run(), "start_run arranca la partida")
	_expect(_state.energy == _state.MAX_ENERGY - _state.ENERGY_COST, "una partida descuenta ENERGY_COST")
	_state.energy = _state.ENERGY_COST - 1
	_state.energy_timestamp = _clock.now()
	_expect(not _state.can_start(), "sin energía suficiente no se puede jugar")
	_expect(not _state.start_run(), "start_run falla sin energía")
	_expect(_state.energy == _state.ENERGY_COST - 1, "un intento fallido no descuenta energía")
	_state.energy = _state.MAX_ENERGY

# --- Tienda --------------------------------------------------------------------

func _price(offer: Dictionary) -> float:
	return float(str(offer.usd).replace(",", "."))

## Cada paquete más caro tiene que dar más cantidad y mejor valor por dólar.
func _test_store_catalogue() -> void:
	for kind in _state.STORE_OFFERS:
		var offers: Array = _state.STORE_OFFERS[kind]
		var paid: Array = offers.filter(func(offer): return offer.has("usd"))
		_expect(paid.size() >= 2, "hay paquetes de pago")
		for i in range(1, paid.size()):
			var previous: Dictionary = paid[i - 1]
			var current: Dictionary = paid[i]
			_expect(_price(current) > _price(previous), "%s cuesta más que %s" % [current.id, previous.id])
			_expect(int(current.amount) > int(previous.amount), "%s da más que %s" % [current.id, previous.id])
			_expect(float(current.amount) / _price(current) >= float(previous.amount) / _price(previous),
				"%s rinde igual o más por dólar que %s" % [current.id, previous.id])
	var ids: Array[String] = _state.store_offer_ids()
	var unique := {}
	for id in ids:
		unique[id] = true
	_expect(unique.size() == ids.size(), "los ids de producto no se repiten")

func _test_store_purchases() -> void:
	var offer: Dictionary = _state.COIN_OFFERS[2]
	var before: int = _state.gold
	_expect(_state.grant_store_offer(str(offer.id), "token-prueba-1"), "una compra válida se entrega")
	_expect(_state.gold == before + int(offer.amount), "entrega la cantidad del catálogo")
	_expect(_state.grant_store_offer(str(offer.id), "token-prueba-1"), "el mismo token se acepta")
	_expect(_state.gold == before + int(offer.amount), "pero no se entrega dos veces")
	_expect(not _state.grant_store_offer("producto_inexistente", "token-prueba-2"), "un producto desconocido se rechaza")
	_expect(not _state.buy_coin_offer(2), "un paquete de pago no se puede comprar con gemas")
	_state.gold = before
	_state.processed_purchases.erase("token-prueba-1")
	# La energía comprada puede pasar el máximo normal, hasta el tope de reserva.
	var energy_offer: Dictionary = _state.ENERGY_OFFERS[2]
	_state.energy = _state.MAX_ENERGY
	_state.grant_store_offer(str(energy_offer.id), "")
	_expect(_state.energy == _state.MAX_ENERGY + int(energy_offer.amount), "la energía comprada supera el máximo")
	_state.energy = _state.ENERGY_OVERFLOW_CAP - 1
	_state.grant_store_offer(str(energy_offer.id), "")
	_expect(_state.energy == _state.ENERGY_OVERFLOW_CAP, "y se detiene en el tope de reserva")
	_state.energy = _state.MAX_ENERGY

func _test_paquetes_de_gemas() -> void:
	var gems: int = _state.gems
	for offer in _state.GEM_OFFERS:
		_expect(_state.store_offer_ids().has(str(offer.id)), "%s se registra en la tienda" % offer.id)
		var before: int = _state.gems
		_expect(_state.grant_store_offer(str(offer.id), "token-" + str(offer.id)), "%s se entrega" % offer.id)
		_state.grant_store_offer(str(offer.id), "token-" + str(offer.id))
		_expect(_state.gems == before + int(offer.amount), "%s da sus gemas una sola vez" % offer.id)
		_state.processed_purchases.erase("token-" + str(offer.id))
	_expect(_state.GEM_OFFERS.size() == 5, "la tienda vende 5 paquetes de gemas")
	_state.gems = gems

func _test_esencia() -> void:
	var essence: int = _state.essence
	for offer in _state.ESSENCE_OFFERS:
		_expect(_state.store_offer_ids().has(str(offer.id)), "%s se registra en la tienda" % offer.id)
		var before: int = _state.essence
		_expect(_state.grant_store_offer(str(offer.id), "token-" + str(offer.id)), "%s se entrega" % offer.id)
		_state.grant_store_offer(str(offer.id), "token-" + str(offer.id))
		_expect(_state.essence == before + int(offer.amount), "%s da su cantidad una sola vez" % offer.id)
		_state.processed_purchases.erase("token-" + str(offer.id))
	_state.essence = essence

func _test_baules_x10() -> void:
	var gems: int = _state.gems
	var items: Array = _state.equipment_inventory.duplicate()
	for i in _state.CHEST_TIERS.size():
		var ten: int = _state.chest_price(i, 10)
		var loose: int = _state.chest_price(i) * 10
		_expect(ten == loose * 9 / 10, "10 baúles cuestan un 10 %% menos (%d)" % ten)
		_expect(_state.chest_price(i) == int(_state.CHEST_TIERS[i].cost), "uno solo mantiene su precio")
		_state.gems = ten - 1
		_expect(_state.open_chests_with_gems(i, 10).is_empty() and _state.gems == ten - 1, "sin gemas para los 10 no se abre ni cobra nada")
		_state.gems = ten
		var owned: int = _state.equipment_inventory.size()
		var daily: int = _state.daily_chests
		var opened: Array = _state.open_chests_with_gems(i, 10)
		_expect(opened.size() == 10 and _state.gems == 0, "con el precio justo se abren los 10")
		_expect(_state.equipment_inventory.size() == owned + 10 and _state.daily_chests == daily + 10, "los 10 llegan a la mochila y cuentan para las misiones")
		var uids := {}
		for item in opened:
			uids[str(item.uid)] = true
			_expect(_state.CHEST_TIERS[i].weights.has(str(item.rarity)), "rareza propia del baúl")
		_expect(uids.size() == 10, "sin identificadores repetidos")
	_expect(_state.open_chests_with_gems(0, 0).is_empty() and _state.open_chests_with_gems(9, 1).is_empty(), "cantidad o baúl inválidos se rechazan")
	_state.gems = gems
	_state.equipment_inventory = items

func _test_reloj_de_arena() -> void:
	var gems: int = _state.gems
	_state.hourglasses = 0
	_state.hourglass_ends_at = 0.0
	_expect(not _state.use_hourglass(), "sin relojes no se puede usar ninguno")
	var amounts: Array = _state.HOURGLASS_OFFERS.map(func(o): return int(o.amount))
	_expect(amounts == [3, 5], "con gemas se vende en packs de 3 y 5 (el de 1 va por anuncio o Esencia)")
	for i in _state.HOURGLASS_OFFERS.size():
		var offer: Dictionary = _state.HOURGLASS_OFFERS[i]
		if i > 0:
			var previous: Dictionary = _state.HOURGLASS_OFFERS[i - 1]
			_expect(float(offer.cost) / offer.amount < float(previous.cost) / previous.amount, "el pack de %d sale mejor por unidad" % offer.amount)
		var owned: int = _state.hourglasses
		_state.gems = int(offer.cost) - 1
		_expect(not _state.buy_hourglass_offer(i) and _state.hourglasses == owned, "sin gemas no se compra")
		_state.gems = int(offer.cost)
		_expect(_state.buy_hourglass_offer(i) and _state.gems == 0 and _state.hourglasses == owned + int(offer.amount), "el pack de %d se entrega y se cobra" % offer.amount)
	_expect(not _state.buy_hourglass_offer(-1) and not _state.buy_hourglass_offer(2), "un pack inexistente se rechaza")
	_state.hourglasses = 9
	for screen in ["playing", "paused", "level_up"]:
		_state.screen = screen
		_expect(not _state.use_hourglass() and _state.hourglasses == 9, "no se activa con una partida en marcha (%s)" % screen)
	_state.screen = "menu"
	_expect(_state.use_hourglass() and _state.hourglasses == 8, "usarlo gasta uno")
	_expect(absi(_state.hourglass_seconds_left() - 1200) <= 1, "dura 20 minutos")
	_state.use_hourglass()
	_expect(absi(_state.hourglass_seconds_left() - 2400) <= 1, "otro suma sus 20 minutos")
	# Guardar, cargar, y datos dañados.
	var payload: Dictionary = _through_json(_state.save_payload())
	_state.load_data(payload.duplicate(true))
	_expect(_state.hourglasses == 7 and absi(_state.hourglass_seconds_left() - 2400) <= 1, "los relojes y el tiempo se guardan")
	# El reloj del dispositivo retrocede una hora: no regala tiempo.
	_state.hourglass_ends_at += 3600.0
	_state._hourglass_seen_at += 3600.0
	_state._tick_hourglass()
	_expect(absi(_state.hourglass_seconds_left() - 2400) <= 2, "atrasar el reloj del dispositivo no da más tiempo")
	_state.hourglass_ends_at = _clock.now() - 1.0
	_state._tick_hourglass()
	_expect(_state.hourglass_seconds_left() == 0 and _state.hourglass_ends_at == 0.0, "al terminar se apaga")
	for key in ["hourglasses", "hourglass_ends_at", "hourglass_seen_at"]:
		payload[key] = "roto"
	_state.load_data(payload)
	_expect(_state.hourglasses == 0 and _state.hourglass_seconds_left() == 0, "un guardado dañado carga sin relojes")
	_state.gems = gems

# --- Mazmorras diarias (odd/tasks/mazmorras-diarias.md) -------------------------

const CATACOMBS := {"id": &"crimson_catacombs", "type": "dungeon", "index": 1, "name": "CATACUMBAS CARMESÍ", "chapter": 101, "daily": true, "loot": "gold", "gold_coin_mult": 15, "gold_reward": 150, "gems_reward": 5, "modifier": "swarm"}
const OBSIDIAN := {"id": &"obsidian_depths", "type": "dungeon", "index": 2, "name": "PROFUNDIDADES DE OBSIDIANA", "chapter": 102, "daily": true, "loot": "gems", "gem_cap": 100, "gold_reward": 220, "gems_reward": 7, "modifier": "hardened"}
const SANCTUM := {"id": &"withered_sanctum", "type": "dungeon", "index": 3, "name": "SANTUARIO MARCHITO", "chapter": 3, "gold_reward": 300, "gems_reward": 9, "modifier": "reckoning"}

func _test_mazmorras_diarias() -> void:
	_reset_run_state()
	_state.load_data({"level": 15, "dungeons_cleared": 2})
	var id := "crimson_catacombs"
	_expect(_state.dungeon_level(id) == 1 and _state.can_enter_dungeon_today(id), "empieza en nivel 1 y con la entrada del día")
	_expect(_state.begin_stage(CATACOMBS) and int(_state.current_stage_context.get("dungeon_level", 0)) == 1, "la partida lleva el nivel de la mazmorra")
	_state.energy = _state.MAX_ENERGY
	_expect(_state.start_run() and not _state.can_enter_dungeon_today(id), "empezar gasta la entrada del día")
	_reset_run_state()
	_expect(not _state.begin_stage(CATACOMBS), "no se puede entrar dos veces el mismo día")
	_expect(_state.can_enter_dungeon_today("obsidian_depths"), "cada mazmorra tiene su propia entrada")
	_expect(_state.begin_stage(SANCTUM) and _state.begin_stage(SANCTUM), "el Santuario no es diario")
	_reset_run_state()
	# Perder no sube el nivel; ganar sí, hasta 6.
	_state._settle_run(false, 10, CATACOMBS.merged({"dungeon_level": 1}))
	_expect(_state.dungeon_level(id) == 1, "perder no sube el nivel")
	_state._settle_run(true, 10, CATACOMBS.merged({"dungeon_level": 1}))
	_expect(_state.dungeon_level(id) == 2, "ganar lo sube a 2")
	for i in 8:
		_state._apply_stage_clear(CATACOMBS)
	_expect(_state.dungeon_level(id) == 6, "no pasa del nivel 6")
	_expect(is_equal_approx(_state.dungeon_loot_multiplier(1), 1.0) and is_equal_approx(_state.dungeon_loot_multiplier(6), 2.25), "botín: x1 en nivel 1, x2,25 en nivel 6")
	_expect(is_equal_approx(_state.dungeon_difficulty_multiplier(1), 1.0) and is_equal_approx(_state.dungeon_difficulty_multiplier(6), 2.0), "enemigos: x1 en nivel 1, x2 en nivel 6")
	# Al día siguiente se puede entrar otra vez; atrasar el reloj no la traba.
	_state.dungeon_entry_day[id] = _clock.today() - 1
	_expect(_state.can_enter_dungeon_today(id), "al día siguiente vuelve la entrada")
	_state.dungeon_entry_day[id] = _clock.today() + 3
	_state._check_period_resets()
	_expect(not _state.can_enter_dungeon_today(id) and _state.dungeon_entry_day[id] == _clock.today() + 1, "un día guardado en el futuro la frena un día como mucho")
	_state.dungeon_entry_day[id] = _clock.today()
	# Guardar y cargar, y datos dañados.
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.dungeon_level(id) == 6 and not _state.can_enter_dungeon_today(id), "nivel y entrada se guardan")
	_state.load_data({"level": 15, "dungeon_levels": {id: 99, "x": "roto"}, "dungeon_entry_day": "roto"})
	_expect(_state.dungeon_level(id) == 6 and _state.dungeon_level("x") == 1 and _state.can_enter_dungeon_today(id), "un guardado dañado carga con valores seguros")
	_state.load_data({})
	_reset_run_state()

func _test_botin_de_mazmorra() -> void:
	_reset_run_state()
	_state.load_data({"level": 15, "dungeons_cleared": 2, "dungeon_levels": {"crimson_catacombs": 3}})
	_state.begin_stage(CATACOMBS)
	_state.screen = "playing"
	var world := _make_world()
	_expect(world.dungeon_level() == 3 and is_equal_approx(world.dungeon_gold_multiplier(), 15.0 * 1.5), "Catacumbas nivel 3: cada moneda vale 22,5")
	_expect(is_equal_approx(world.dungeon_difficulty(), 1.4) and is_equal_approx(world._boss_time(), 300.0), "nivel 3: enemigos x1,4 y jefe a los 5 minutos")
	var gold: int = _state.gold
	world._gold_fraction = 0.0
	world._collect_coins(2)
	_expect(_state.gold - gold == int(floor(2 * world.gold_multiplier() * 22.5 + 0.0001)), "las monedas pagan el multiplicador")
	_expect(world.dungeon_gem_cap() == 0, "Catacumbas no suelta gemas")
	_drop_world(world)
	_reset_run_state()
	# Obsidiana nivel 1: gemas en vez de oro, hasta 100.
	_state.load_data({"level": 15, "dungeons_cleared": 2})
	_state.begin_stage(OBSIDIAN)
	_state.screen = "playing"
	world = _make_world()
	_expect(world.dungeon_gem_cap() == 100 and is_equal_approx(world.dungeon_gold_multiplier(), 1.0), "Obsidiana nivel 1: hasta 100 gemas")
	var orbs_before: int = world.orbs.size()
	for i in 60:
		world._drop_coins(Vector2(40 + i, 0), 1)
	var gem_orbs: Array = world.orbs.filter(func(o): return o.is_gems)
	var dropped := 0
	for orb in gem_orbs:
		dropped += orb.value
	_expect(dropped == 100 and world._dungeon_gems_dropped == 100, "suelta exactamente 100 y para (%d)" % dropped)
	_expect(world.orbs.size() > orbs_before + gem_orbs.size() - 1, "pasado el tope, cae experiencia en su lugar")
	_expect(not gem_orbs.any(func(o): return o.is_gold), "las gemas no son monedas")
	var gems: int = _state.gems
	var first: Node = gem_orbs[0]
	var first_value: int = first.value
	first.collected = true
	world._on_orb_removed(first)
	_expect(_state.gems == gems + first_value and world.dungeon_gems_this_run() == first_value, "juntar una gema la suma al perfil")
	# Guardar a mitad de partida conserva lo juntado y el tope.
	_expect(world.suspend(), "se puede guardar a mitad de la mazmorra")
	var saved: Dictionary = _through_json(_state.active_run)
	_drop_world(world)
	_state.screen = "menu"
	_state.active_run = saved
	var resumed := _make_world(_state.prepare_resume())
	_expect(resumed.dungeon_level() == 1 and resumed.dungeon_gems_this_run() == first_value and resumed._dungeon_gems_dropped == 100, "reanudar conserva nivel, gemas y tope")
	_expect(resumed.orbs.filter(func(o): return o.is_gems).size() == gem_orbs.size() - 1, "las gemas del suelo vuelven como gemas")
	# El daño escala con el nivel: en el 6, cada golpe de medio corazón quita uno entero.
	_state.current_stage_context["dungeon_level"] = 6
	_expect(resumed.incoming_damage(1) == 2 and resumed.incoming_damage(2) == 4, "nivel 6: el daño se duplica")
	_state.current_stage_context["dungeon_level"] = 1
	_expect(resumed.incoming_damage(1) == 1, "nivel 1: daño normal")
	_drop_world(resumed)
	_reset_run_state()
	# El Santuario sigue igual: 15 minutos y sin multiplicadores.
	_state.begin_stage(SANCTUM)
	world = _make_world()
	_expect(world.dungeon_level() == 0 and is_equal_approx(world._boss_time(), 900.0) and world.incoming_damage(1) == 1, "el Santuario no cambia")
	_drop_world(world)
	_state.load_data({})
	_reset_run_state()

func _test_tema_de_mazmorra() -> void:
	var enemy_script: GDScript = load("res://scripts/components/enemy.gd")
	for theme in [101, 102]:
		_expect(ResourceLoader.exists(ChapterCatalog.floor_path(theme)), "el tema %d tiene suelo (propio o prestado)" % theme)
		_expect(DirAccess.dir_exists_absolute(ChapterCatalog.decor_dir(theme)), "el tema %d tiene decorados (propios o prestados)" % theme)
		_expect(ResourceLoader.exists(ChapterCatalog.boss_art(theme)), "el tema %d tiene jefe propio" % theme)
		for folder in ["chaser", "fast", "tank", "shooter", "charger", "elite"]:
			var art: Dictionary = enemy_script.walk_art(folder, theme)
			var frames: Array = art["side"]
			var own := frames.size() == 3 and str((frames[0] as Texture2D).resource_path).contains("/luz/" if theme == 101 else "/void/")
			_expect(own and frames[0] != frames[2] and (art["front"] as Array).size() == 3 and int(art["facing"]) == 1 and bool(art["pixel"]), "tema %d: %s usa su dibujo" % [theme, folder])
	_expect(ChapterCatalog.floor_path(ChapterCatalog.THEME_LUZ).ends_with("mazmorra_luz.png") and ChapterCatalog.floor_path(ChapterCatalog.THEME_VOID).ends_with("mazmorra_void.png"), "las mazmorras usan su propio suelo")
	_expect(ChapterCatalog.decor_dir(ChapterCatalog.THEME_LUZ).ends_with("/luz/") and ChapterCatalog.decor_dir(ChapterCatalog.THEME_VOID).ends_with("/void/"), "y sus propios decorados")
	for theme_dir: String in ["luz", "void"]:
		for prop: String in ["pilar", "lapida", "brasero", "cristal", "calaveras"]:
			_expect(ResourceLoader.exists("res://assets/mundo/decorados/%s/%s.png" % [theme_dir, prop]), "el menú encuentra %s/%s" % [theme_dir, prop])
	_expect(ChapterCatalog.info(101)["name"] == "CATACUMBAS CARMESÍ" and ChapterCatalog.info(5)["name"] == "GLACIAR ARCANO", "los temas no pisan la campaña")

## Nobody walks backwards: the art shown always faces the way of the movement.
func _test_miran_hacia_donde_caminan() -> void:
	# Heroes: which drawing is used for "right" (looked at one by one).
	var right_files := {"Vaelor": "LLL", "Azyren": "LLL", "Orven": "LLL", "Zerath": "LLL", "Sylven": "RRR", "Halvek": "LLL", "Mordrak": "LLL", "Kaelgor": "RRR", "Torvak": "LRR", "Theron": "RRR", "Cinder": "RRR", "Eldren": "LLL", "Raiken": "LLL", "Darven": "RRR"}
	var seen := 0
	for folder in DirAccess.get_directories_at(CharacterAnimations.BASE_DIR):
		var hero := folder.get_slice("(", 1).trim_suffix(")")
		if not right_files.has(hero):
			continue
		seen += 1
		var frames := CharacterAnimations.build_sprite_frames(folder)
		for i in 3:
			var file: String = "right" if right_files[hero][i] == "R" else "left"
			var other: String = "left" if file == "right" else "right"
			_expect(frames.get_frame_texture("walk_right", i).resource_path.ends_with("walk_%s_%02d.png" % [file, i]), "%s camina a la derecha mirando a la derecha (%d)" % [hero, i])
			_expect(frames.get_frame_texture("walk_left", i).resource_path.ends_with("walk_%s_%02d.png" % [other, i]), "%s camina a la izquierda mirando a la izquierda (%d)" % [hero, i])
	_expect(seen == right_files.size(), "se revisan los %d héroes" % right_files.size())
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var player: Node = world.player
	player._update_animation(Vector2.LEFT, 0.01)
	player.play_attack()
	_expect(player._sprite.flip_h, "ataca hacia la izquierda si camina a la izquierda")
	player._update_animation(Vector2.RIGHT, 0.01)
	_expect(not player._sprite.flip_h, "si gira durante el ataque, el ataque gira")
	player._update_animation(Vector2.LEFT, 1.0)
	player._update_animation(Vector2.LEFT, 0.01)
	_expect(player._sprite.animation == "walk_left" and not player._sprite.flip_h, "y al terminar camina sin espejar")
	_drop_world(world)
	# Enemies: art looking right is mirrored only when walking left.
	var enemy: Node = load("res://scripts/components/enemy.gd").new()
	for chapter in [1, 2, 3, 4, 5, ChapterCatalog.THEME_LUZ, ChapterCatalog.THEME_VOID]:
		_state.current_stage_context = {"chapter": chapter}
		for archetype in 5:
			enemy.archetype = archetype
			var sideways: bool = int(enemy._own_art()["facing"]) == 1
			_expect(sideways, "cap %d tipo %d: el arte mira a la derecha" % [chapter, archetype])
			for direction: Vector2 in [Vector2.LEFT, Vector2(-0.3, -1).normalized()]:
				enemy.velocity = direction * 60.0
				enemy._update_view()
				var from_side: bool = enemy._shown_view() == "side"
				_expect(from_side == (direction == Vector2.LEFT or (enemy._own_art()["back"] as Array).is_empty()), "cap %d tipo %d: de costado, o de espalda si tiene esa vista" % [chapter, archetype])
				_expect(enemy._face_left and enemy.faces_left() == (sideways and from_side), "cap %d tipo %d mira a la izquierda" % [chapter, archetype])
				enemy.velocity.x *= -1.0
				enemy._update_view()
				_expect(not enemy._face_left and not enemy.faces_left(), "cap %d tipo %d mira a la derecha" % [chapter, archetype])
			enemy.velocity = Vector2.DOWN * 60.0
			enemy._update_view()
			_expect(enemy._view == "front", "cap %d tipo %d baja de frente" % [chapter, archetype])
	enemy.free()
	_reset_run_state()
	# Bosses: one facing per pose (idle, attack_01, attack_02) and a walk that looks right.
	var boss_script: GDScript = load("res://scripts/components/boss_enemy.gd")
	var infos: Dictionary = boss_script.get_script_constant_map()["VARIANT_INFO"]
	for variant: int in infos:
		var folder := str(infos[variant]["folder"])
		var boss: Node = boss_script.new()
		boss.configure_variant(variant)
		_expect(boss._poses[0].resource_path.contains(folder) and boss._tint == Color.WHITE, "%s usa sus propias poses" % folder)
		boss.velocity = Vector2.LEFT * 50.0
		var walk: Array = boss._current_picture()
		_expect(walk[0].resource_path.contains(folder + "/walk_") and walk[1] == 1, "%s camina con su caminata" % folder)
		boss._state = "telegraph"
		boss._pattern_index = 1
		_expect(boss._current_picture()[0].resource_path.ends_with(folder + "/attack_02.png"), "%s ataca con su pose" % folder)
		boss.free()
	for theme: int in [ChapterCatalog.THEME_LUZ, ChapterCatalog.THEME_VOID]:
		var boss: Node = boss_script.new()
		boss.configure_variant(boss_script.Variant.STANDARD)
		boss.use_art(load(ChapterCatalog.boss_art(theme)), ChapterCatalog.boss_walk(theme))
		for way: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			boss.velocity = way * 50.0
			boss._update_view()
			var view := "front" if way == Vector2.DOWN else "side_right"
			if way == Vector2.UP and (boss._walk["back"] as Array).size() == 3:
				view = "back"
			var shown: Array = boss._current_picture()
			_expect(shown[0].resource_path.contains("/boss/%s/walk_" % view) and shown[1] == int(view == "side_right"), "el jefe del tema %d camina con %s" % [theme, view])
		boss.free()
	var facings := infos.values().map(func(info): return info["facing"])
	_expect(facings == [[1, -1, 0], [-1, -1, 1], [0, 1, 0], [1, 1, 1], [1, 1, 0]], "los jefes declaran hacia dónde mira cada pose")

func _blank_pictures(count: int) -> Array[Texture2D]:
	var pictures: Array[Texture2D] = []
	for i in count:
		pictures.append(ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)))
	return pictures

## The front and back views are used as soon as they exist; the art itself is
## not needed here.
func _test_vistas_de_frente_y_espalda() -> void:
	for case: Array in [[Vector2.DOWN, "back", "front"], [Vector2.UP, "side", "back"], [Vector2.LEFT, "front", "side"],
			[Vector2(1, 1.1), "front", "front"], [Vector2(1, 1.1), "side", "side"], [Vector2(1, -1.1), "front", "side"], [Vector2(1, 1.1), "back", "side"]]:
		_expect(CharacterAnimations.view_towards(case[0], case[1]) == case[2], "yendo a %s desde %s se ve %s" % case)
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var player: Node = world.player
	var frames := CharacterAnimations.build_sprite_frames("variante_01_baculo (Vaelor)")
	for anim in ["walk_front", "walk_back", "idle_front", "idle_back", "attack_front", "attack_back"]:
		if frames.has_animation(anim):
			frames.remove_animation(anim)
	player._sprite.sprite_frames = frames
	player._update_animation(Vector2.RIGHT, 0.01)
	player._update_animation(Vector2.UP, 0.01)
	_expect(player._sprite.animation == "walk_right", "sin vista de espalda, sube de costado")
	for view in ["front", "back"]:
		CharacterAnimations.add_walk_view(frames, view, _blank_pictures(3))
	player._update_animation(Vector2.UP, 0.01)
	_expect(player._sprite.animation == "walk_back", "sube de espalda")
	player._update_animation(Vector2.DOWN, 0.01)
	_expect(player._sprite.animation == "walk_front", "baja de frente")
	player._update_animation(Vector2.ZERO, 0.01)
	_expect(player._sprite.animation == "idle_front", "y se queda de frente al parar")
	player.play_attack(Vector2.UP)
	_expect(player._sprite.animation == "attack", "sin ataque de espalda, usa el de costado")
	frames.add_animation("attack_back")
	for picture in _blank_pictures(2):
		frames.add_frame("attack_back", picture)
	player.play_attack(Vector2.UP)
	_expect(player._sprite.animation == "attack_back" and not player._sprite.flip_h, "ataca hacia arriba de espalda")
	_expect(player.muzzle_position(Vector2.UP, false, false).y < player.global_position.y - 20.0, "y el tiro sale de arriba")
	player.play_attack(Vector2.UP, true)
	_expect(player._sprite.flip_h, "la otra mano es el mismo dibujo espejado")
	player._update_animation(Vector2.ZERO, 5.0)
	player._update_animation(Vector2.ZERO, 0.01)
	_expect(player._sprite.animation == "idle_back" and not player._sprite.flip_h, "y se queda mirando a donde atacó")
	_drop_world(world)
	var enemy: Node = load("res://scripts/components/enemy.gd").new()
	_state.current_stage_context = {"chapter": 4}
	enemy._own_art()
	enemy._art = enemy._art.duplicate()
	enemy._art["back"] = _blank_pictures(3)
	enemy.velocity = Vector2.UP * 60.0
	enemy._update_view()
	_expect(enemy._current_frames() == enemy._art["back"] and not enemy.faces_left(), "un enemigo con vista de espalda la usa al subir")
	enemy.free()
	_reset_run_state()

## Ranged heroes and shooters turn to the target before the shot leaves.
func _test_gira_antes_de_disparar() -> void:
	var hero_before := [_state.selected_character_id, _state.selected_character_sprite_folder]
	for hero in ["variante_01", "variante_05", "variante_11"]:
		var world := _duel(hero, 1, [Vector2(-200, 0)])
		world.player._facing_right = true
		_expect(_attack_once(world), "%s ataca" % hero)
		_expect(world.projectiles.is_empty() and world.player._sprite.flip_h, "%s primero gira" % hero)
		world._tick_weapon_bursts(world.SHOT_WINDUP * 0.5)
		_expect(world.projectiles.is_empty(), "%s todavía no dispara" % hero)
		world._tick_weapon_bursts(world.SHOT_WINDUP * 0.6)
		_expect(world.projectiles.size() == 1, "%s y después dispara" % hero)
		_expect(world.projectiles[0].position.x < world.player.position.x and world.projectiles[0].direction.x < 0.0, "%s: el tiro sale del lado del enemigo" % hero)
		_end_duel(world, hero_before)
	var world := _duel("variante_01", 1, [Vector2(-200, 0)])
	var id: String = world.own_weapon_id()
	_attack_once(world)
	world.skill_timers[id] = 0.0
	world.enemies[0].dead = true
	world._tick_weapon_bursts(1.0)
	_expect(world.projectiles.is_empty() and world.skill_timers[id] > 5.0 and world._weapon_bursts.is_empty(), "si el objetivo muere mientras gira, no pierde el ataque")
	# A shooter backing off looks at the hero while it shoots.
	var shooter: Node = world.enemies[0]
	shooter.dead = false
	shooter.target = world.player
	shooter.global_position = world.player.global_position + Vector2(-100, 0)
	shooter._shoot_clock = 1.0
	shooter._process_shooter(0.01)
	shooter._update_view()
	_expect(shooter._face_left, "un tirador que retrocede mira hacia donde va")
	shooter._shoot_clock = shooter.SHOOTER_FIRE_INTERVAL - 0.1
	shooter._process_shooter(0.01)
	shooter._update_view()
	_expect(not shooter._face_left, "y gira hacia el héroe antes de disparar")
	_end_duel(world, hero_before)

## A rarer copy of an item has everything the lower one has, never less, and
## saves from when the secondary stats were rolled get the recipe's.
func _test_rareza_solo_suma() -> void:
	for entry: Dictionary in EquipmentCatalog.RECIPES:
		var id := str(entry["id"])
		var raised := EquipmentCatalog.make_item(id, id + "_1", "common")
		var lower := EquipmentCatalog.item_stats(raised)
		for rarity: String in EquipmentCatalog.RARITIES:
			var item := EquipmentCatalog.make_item(id, id + "_1", rarity)
			var stats := EquipmentCatalog.item_stats(item)
			_expect((item["subs"] as Array).size() == int(EquipmentCatalog.SUB_COUNT[rarity]) and stats.size() == int(EquipmentCatalog.SUB_COUNT[rarity]) + 1, "%s %s: abre sus secundarias, sin repetir" % [id, rarity])
			_expect(lower.keys().all(func(stat): return float(stats.get(stat, 0.0)) >= float(lower[stat])), "%s %s: no pierde ni baja nada" % [id, rarity])
			if rarity != "common":
				EquipmentCatalog.raise_rarity(raised)
				_expect(raised["rarity"] == rarity and raised["subs"] == item["subs"], "%s %s: fusionada es igual a una encontrada" % [id, rarity])
			lower = stats
	var before: Dictionary = _through_json(_state.save_payload())
	var payload: Dictionary = before.duplicate(true)
	var old := EquipmentCatalog.make_item("eclipse_crown", "eclipse_crown_900", "uncommon")
	old["level"] = 7
	old["subs"] = [{"stat": "magnet", "base": 10.0}]
	var retired := EquipmentCatalog.make_item("iron_helm", "iron_helm_901", "rare")
	retired["subs"] = [{"stat": "regen", "base": 1.0}, {"stat": "area", "base": 6.0}]
	payload["equipment_inventory"] = [old, retired]
	payload["equipped_by_type"] = {"helmet": "eclipse_crown_900"}
	for turn in 2:
		_state.load_data(_through_json(payload))
		var crown: Dictionary = _state.equipment_inventory[0]
		_expect(EquipmentCatalog.item_stats(crown).keys() == ["block", "proj_speed"] and int(crown["level"]) == 7 and _state._is_equipped(crown), "la corona guardada toma su secundaria, con su nivel y puesta")
		_expect(EquipmentCatalog.item_stats(_state.equipment_inventory[1]).keys() == ["block", "xp", "gold"], "y se va la regeneración retirada")
		payload = _state.save_payload()
	_state.load_data(before)

func _test_decorados_con_vida() -> void:
	var motion: GDScript = load("res://scripts/components/decor_motion.gd")
	var reduce: bool = _state.reduce_motion
	_state.reduce_motion = false
	var uniforms: Array = motion.SHADER.get_shader_uniform_list().map(func(u): return u["name"])
	for key: String in motion.KINDS:
		for value: String in motion.KINDS[key]:
			_expect(value in uniforms, "%s: el shader tiene %s" % [key, value])
	var still: Array[String] = []
	for chapter in [1, 2, 3, 4, 5, ChapterCatalog.THEME_LUZ, ChapterCatalog.THEME_VOID]:
		for file in ResourceLoader.list_directory(ChapterCatalog.decor_dir(chapter)):
			if file.ends_with(".png") and motion.material_for(file) == null and file.get_basename() not in still:
				still.append(file.get_basename())
	still.sort()
	_expect(still == ["arco_ruinas", "fragmentos_hielo"], "solo quedan quietos el arco y los fragmentos (%s)" % [still])
	_expect(motion.kind("roca_llameante") == "roca_llameante" and motion.kind("roca_2") == "roca", "gana el nombre más largo")
	var brazier := load("res://assets/mundo/decorados/cap1/brasero.png") as Texture2D
	var ground: Node2D = load("res://scripts/components/biome_ground.gd").new()
	var made: Array = ground.place_decor(Vector2(10, 10), "brasero", brazier, 54.0, false)
	_expect(made.size() == 2 and (made[0].material != null or made[0] is AnimatedSprite2D), "el brasero del mapa se mueve y sigue siendo sólido")
	var frames: SpriteFrames = motion.build_frames(_blank_pictures(4))
	_expect(frames.get_frame_count("move") == 4 and frames.get_animation_loop("move"), "con cuadros propios, los repite")
	_state.reduce_motion = true
	made = ground.place_decor(Vector2(10, 10), "brasero", brazier, 54.0, false)
	_expect(made[0] is Sprite2D and made[0].material == null, "con menos movimiento queda quieto")
	var frost := load("res://assets/mundo/decorados/cap5/arco_ruinas.png") as Texture2D
	for calm in [false, true]:
		_state.reduce_motion = calm
		for chapter in [4, 5]:
			var glacier: Node2D = load("res://scripts/components/biome_ground.gd").new()
			glacier.setup(chapter)
			var arch: Node2D = glacier.place_decor(Vector2(10, 10), "arco_ruinas", frost, 54.0, false)[0]
			_expect((arch.material != null) == (chapter == 5) and (glacier._floor_sprite.material != null) == (chapter == 5), "solo el Glaciar Arcano tiñe suelo y decorados (cap %d, menos movimiento %s)" % [chapter, calm])
			glacier.free()
	_state.reduce_motion = reduce
	ground.free()

## Open maps: a ring closes around the hero and the boss, and nobody leaves.
func _test_anillo_del_jefe() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.player.position = Vector2(300, -200)
	world.debug.run("miniboss")
	_expect(world.enemies.back().elite_tier == 2, "el botón MINIJEFE lo hace aparecer")
	world.debug.run("boss")
	world.debug.run("boss")
	_expect(world.enemies.filter(func(e): return e.is_boss).size() == 1, "el botón JEFE saca uno solo")
	var ring: Node2D = world.boss_ring()
	_expect(ring != null and ring.position == Vector2(300, -200), "el anillo se cierra alrededor del héroe")
	_expect(not world.boss.is_physics_processing() and not ring.is_closed(), "el jefe no ataca mientras se cierra")
	for i in 80:
		ring._physics_process(1.0 / 60.0)
	_expect(ring.is_closed() and world.boss.is_physics_processing() and world.boss.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(world.boss.modulate.a, 1.0), "cerrado, el jefe pelea")
	world.spawn_pickup(ring.position + Vector2(0, 900), load("res://scripts/components/pickup.gd").Kind.CHEST)
	for way: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2(1, 1)]:
		world.player.position = ring.position + way * 2000.0
		world.boss.position = ring.position - way * 2000.0
		ring._physics_process(0.016)
		_expect(world.player.position.distance_to(ring.position) < ring.RADIUS and world.boss.position.distance_to(ring.position) < ring.RADIUS, "ni el héroe ni el jefe salen del anillo")
	_expect(world.pickups.back().position.is_equal_approx(ring.position + Vector2(0, 900)), "un cofre que quedó afuera sigue afuera")
	var snapshot: Dictionary = _through_json(world.capture_snapshot())
	var center: Vector2 = ring.position
	world.suspend()
	_drop_world(world)
	_state.screen = "menu"
	_state.active_run = snapshot
	var resumed := _make_world(_state.prepare_resume())
	_expect(resumed.boss_ring() != null and resumed.boss_ring().position.is_equal_approx(center) and resumed.boss_ring().is_closed(), "al reanudar, el anillo sigue en su lugar")
	_expect(resumed.boss.is_physics_processing(), "y el jefe pelea")
	_state.screen = "playing"
	ring = resumed.boss_ring()
	resumed.boss.dead = true
	for i in 40:
		ring._physics_process(1.0 / 60.0)
	_expect(ring.is_queued_for_deletion() and resumed.boss_ring() != null, "sin jefe, el anillo se apaga")
	_drop_world(resumed)
	# An older save has no ring.
	snapshot["world"].erase("boss_ring")
	_state.screen = "menu"
	_state.active_run = snapshot
	resumed = _make_world(_state.prepare_resume())
	_expect(resumed.boss_ring() != null and resumed.boss_ring().position.is_equal_approx(resumed.player.position), "una partida vieja cierra el anillo sobre el héroe")
	_drop_world(resumed)
	# The daily dungeons are closed already.
	_state.current_stage_context = {"chapter": ChapterCatalog.THEME_LUZ}
	_state.screen = "playing"
	world = _make_world()
	world.spawn_boss()
	_expect(world.boss_ring() == null, "las mazmorras cerradas no llevan anillo")
	_drop_world(world)
	_reset_run_state()

## Order of toughness, and attacks one can still walk out of.
func _test_jefes_mas_duros() -> void:
	var enemy_script: GDScript = load("res://scripts/components/enemy.gd")
	var hero := Node2D.new()
	var life := []
	for kind in 3: # élite chaser, mini-boss, boss
		var enemy: Node = enemy_script.new()
		enemy.setup(hero, 1.0, kind == 2, 2 if kind == 1 else 0) # tank, chaser
		if kind < 2:
			enemy.make_elite(kind + 1)
		life.append(enemy.max_hp)
		enemy.free()
	hero.free()
	_expect(life == [240, 450, 900], "vida de élite, mini-jefe y jefe: %s" % str(life))
	var boss: Dictionary = load("res://scripts/components/boss_enemy.gd").get_script_constant_map()
	var walked: float = 220.0 * float(boss["TELEGRAPH_TIME"])
	for area in ["SLAM_RADIUS", "SWEEP_RADIUS"]:
		_expect(float(boss[area]) < walked, "se puede salir a pie de %s" % area)
	_expect(sin(float(boss["CONE_HALF_ANGLE"])) * float(boss["CONE_RADIUS"]) < walked, "se puede salir a pie del cono")

## Vida, velocidad y ritmo propios de cada jefe, una sola vez, con el arte del
## capítulo o con el de una mazmorra.
func _test_jefes_con_sus_ajustes() -> void:
	_reset_run_state()
	var boss_script: GDScript = load("res://scripts/components/boss_enemy.gd")
	var expected := { # capítulo: [vida, velocidad, ritmo]
		1: [900, 1.0, 1.0], 2: [1125, 0.85, 1.1], 3: [990, 1.1, 0.8], 4: [2812, 0.85, 0.6], 5: [2970, 1.1, 0.5],
		101: [900, 1.0, 1.0], 102: [1125, 0.85, 1.1],
	}
	var hero := Node2D.new()
	for chapter in expected:
		_state.current_stage_context = {"chapter": chapter}
		var world: Node = load("res://scripts/game_world.gd").new()
		var boss: Node = boss_script.new()
		boss.setup(hero, 1.0, true)
		boss.configure_variant(world._boss_variant_for_chapter())
		world._dress_boss(boss)
		var want: Array = expected[chapter]
		_expect(boss.hp == want[0] and boss.max_hp == want[0], "capítulo %d: vida %d" % [chapter, boss.max_hp])
		_expect(is_equal_approx(boss.move_speed, 52.0 * want[1]) and is_equal_approx(boss.pattern_cooldown, boss.PATTERN_COOLDOWN * want[2]), "capítulo %d: velocidad y ritmo" % chapter)
		boss.free()
		world.free()
	hero.free()
	_state.current_stage_context = {}
	_reset_run_state()

## Capítulos 4 y 5: los ataques de área toman medio anillo, con salida a pie.
func _test_jefes_del_glaciar() -> void:
	_reset_run_state()
	var stage := STAGE_ONE.duplicate()
	stage["chapter"] = 4
	_state.begin_stage(stage)
	_state.screen = "playing"
	var world := _make_world()
	world.debug.run("boss")
	var boss: Node2D = world.boss
	var ring: Node2D = world.boss_ring()
	var walk: float = 220.0 * 0.9 * boss.telegraph_time # el héroe más lento
	var fair := true
	var caught := true
	for i in 60:
		var spot := Vector2.from_angle(randf() * TAU) * randf_range(0.0, ring.RADIUS - ring.HERO_MARGIN)
		world.player.position = ring.position + spot
		boss.position = ring.position + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 380.0)
		boss._begin_pattern()
		caught = caught and boss._in_half()
		var depth: float = spot.dot(boss._half_side)
		world.player.position -= boss._half_side * (depth + 1.0)
		fair = fair and depth < walk and not boss._in_half() and world.player.position.distance_to(ring.position) <= ring.RADIUS
	_expect(caught, "el héroe siempre queda en la mitad atacada")
	_expect(fair, "y siempre puede salir a pie, sin dejar el anillo")
	# Less than a pixel from the center, on the far side from the boss.
	world.player.position = ring.position + Vector2(0.5, 0.0)
	boss.position = ring.position + Vector2(200.0, 0.0)
	boss._begin_pattern()
	_expect(boss._in_half(), "también casi en el centro del anillo")
	var zones: Array = boss._zone_points()
	_expect(zones.size() == 10 and zones.slice(1).all(func(at): return (at - ring.position).dot(boss._half_side) > 0.0 and at.distance_to(ring.position) < ring.RADIUS), "las zonas llenan esa mitad")
	_drop_world(world)
	# El mini-jefe: más vida y un golpe de medio círculo.
	var life := {}
	for chapter in [3, 4, 5]:
		stage["chapter"] = chapter
		_reset_run_state()
		_state.begin_stage(stage)
		_state.screen = "playing"
		world = _make_world()
		var mini: Node2D = world._spawn_enemy_at(world.player.position + Vector2(120, 0), 2, 2)
		life[chapter] = mini.max_hp
		var stopped := false
		for i in 40:
			stopped = mini._tick_swipe(0.05) or stopped
		_expect(stopped == (chapter >= 4), "capítulo %d: el mini-jefe %s ataque de área" % [chapter, "tiene" if chapter >= 4 else "no tiene"])
		if stopped:
			_expect(mini._swipe.hits(Vector2(-150, 60)) and not mini._swipe.hits(Vector2(30, 0)) and not mini._swipe.hits(Vector2(-200, 0)), "pega en el medio círculo de adelante")
			var before: int = world.player.hp
			world.hero_shield = 0
			world._run_upgrades = {}
			world._equip = {}
			world.player.invulnerable = 0.0
			mini.hit_clock = 5.0
			for i in 20:
				mini._tick_swipe(0.05)
			_expect(world.player.hp < before, "y quita vida si no te corres")
		_drop_world(world)
	_expect(life[4] > life[3] * 2 and life[5] == life[4], "y más vida desde el capítulo 4 (%s)" % str(life))
	_reset_run_state()

## La nieve es del mapa: el HUD, la pausa y la subida de nivel van encima.
func _test_nieve_debajo_de_los_menus() -> void:
	_reset_run_state()
	var stage := STAGE_ONE.duplicate()
	stage["chapter"] = 4
	_state.begin_stage(stage)
	var world := _make_world()
	var snow: Array = world.get_children().filter(func(c): return c is CanvasLayer)
	var ui: CanvasLayer = load("res://scripts/ui.gd").new()
	root.add_child(ui)
	ui.setup(world)
	_expect(snow.size() == 1 and snow[0].layer < ui.layer, "la nieve queda debajo de la interfaz")
	ui.free()
	_drop_world(world)
	_reset_run_state()

## Al aparecer el jefe, los demás enemigos se van y no vienen más.
func _test_jefe_pelea_solo() -> void:
	for chapter in [1, ChapterCatalog.THEME_VOID]:
		_reset_run_state()
		var stage := STAGE_ONE.duplicate()
		stage["chapter"] = chapter
		_state.begin_stage(stage)
		_state.screen = "playing"
		var world := _make_world()
		for i in 6:
			world._spawn_enemy_at(world.player.position + Vector2(200 + i * 20, 0), 0)
			world.spawn_enemy()
		world.spawn_elite(1)
		var kills: int = world.kills
		var drops: int = world.pickups.size()
		world.spawn_boss()
		_expect(world.enemies.all(func(e): return not is_instance_valid(e) or e.dead or e.is_boss), "tema %d: queda solo el jefe" % chapter)
		_expect(world.kills == kills and world.pickups.size() == drops, "sin contar bajas ni soltar premios")
		_expect(world._boss_on_field(), "y ya no aparecen enemigos")
		if world.arena() != null:
			_expect(world.arena()._rifts.all(func(rift): return rift.pending.is_empty()), "ni quedan saliendo de las grietas")
		_drop_world(world)
	_reset_run_state()

## Runs the arena (and its rifts) for `seconds` without waiting for frames.
func _step_arena(arena: Node, seconds: float) -> void:
	var steps := int(ceil(seconds / 0.05))
	for i in steps:
		arena._physics_process(0.05)
		for rift in arena._rifts.duplicate() + ([arena._boss_rift] if arena._boss_rift != null else []):
			if is_instance_valid(rift) and not rift.is_queued_for_deletion():
				rift._physics_process(0.05)

func _test_arena_de_catacumbas() -> void:
	_reset_run_state()
	_state.load_data({"level": 15, "dungeons_cleared": 2})
	_state.begin_stage(SANCTUM)
	_state.screen = "playing"
	var world := _make_world()
	_expect(world.arena() == null, "el Santuario sigue con el mapa abierto")
	_drop_world(world)
	_reset_run_state()
	_state.load_data({"level": 15, "dungeons_cleared": 2})
	_state.begin_stage(CATACOMBS)
	_state.screen = "playing"
	world = _make_world()
	var arena: Node = world.arena()
	_expect(arena != null and arena.style == "portals" and arena.portals.size() == 4, "Catacumbas: arena cerrada con 4 portales")
	var walls: Array = arena.get_children().filter(func(n: Node) -> bool: return n is StaticBody2D)
	_expect(walls.size() == 4, "tiene 4 paredes que no se cruzan")
	var rect: Rect2 = arena.rect
	_expect(rect.size.x < 1400.0 and rect.size.y < 1800.0, "es un mapa chico")
	var near_portal := func(e: Node) -> bool:
		for p: Vector2 in arena.portals:
			if e.position.distance_to(p) < 70.0:
				return true
		return false
	_expect(world.enemies.size() == 4 and world.enemies.all(near_portal), "los primeros enemigos salen de los portales")
	world.spawn_enemy()
	world.spawn_elite(1)
	world.run_wave_event("ring")
	_expect(world.enemies.size() == 4 + 2 + 24 and world.enemies.all(near_portal), "élites y hordas también salen de los portales")
	_expect(world.enemies.all(func(e: Node) -> bool: return rect.has_point(e.position)), "todo nace dentro de la arena")
	world.player.position = Vector2(5000, -5000)
	arena._physics_process(0.05)
	_expect(rect.grow(41.0).has_point(world.player.position), "el héroe no puede salir de la arena")
	# El jefe cae del cielo.
	world.elapsed = 300.0
	world.player.position = Vector2.ZERO
	world.spawn_boss()
	_expect(arena.boss_arriving() and not world.boss_spawned and world.boss == null, "primero aparece la sombra, todavía sin jefe")
	world.spawn_boss()
	_step_arena(arena, 1.5)
	_expect(is_instance_valid(world.boss) and world.boss_spawned and not world.boss.is_physics_processing(), "el jefe cae y en el aire no ataca")
	_expect(world.enemies.filter(func(e: Node) -> bool: return e.is_boss).size() == 1, "un solo jefe aunque se pida dos veces")
	_step_arena(arena, 0.5)
	_expect(not arena.boss_arriving() and world.boss.is_physics_processing() and world.boss.position.distance_to(arena._boss_at) < 1.0, "aterriza y empieza a pelear")
	_expect(world.boss.position.distance_to(world.player.position) >= arena.BOSS_LANDING_PUSH - 1.0, "no cae encima del héroe")
	_expect(world.boss.display_name == "Guardián del Alba", "el jefe tiene nombre propio")
	world.boss.position = Vector2(9000, 0)
	arena._physics_process(0.05)
	_expect(rect.has_point(world.boss.position), "el jefe tampoco sale de la arena")
	_drop_world(world)
	# Guardar mientras cae: al volver, cae de nuevo.
	_reset_run_state()
	_state.load_data({"level": 15, "dungeons_cleared": 2})
	_state.begin_stage(CATACOMBS)
	_state.screen = "playing"
	world = _make_world()
	world.elapsed = 300.0
	world.spawn_boss()
	_step_arena(world.arena(), 0.5)
	_expect(world.suspend(), "se puede guardar con el jefe llegando")
	_state.active_run = _through_json(_state.active_run)
	_drop_world(world)
	world = _make_world(_state.prepare_resume())
	_state.screen = "playing"
	_expect(not world.boss_spawned and world.arena() != null and not world.arena().boss_arriving(), "al volver no hay jefe a medias")
	world.spawn_boss()
	_expect(world.arena().boss_arriving(), "y vuelve a caer")
	_drop_world(world)
	_reset_run_state()

func _test_arena_de_obsidiana() -> void:
	_reset_run_state()
	_state.load_data({"level": 15, "dungeons_cleared": 2})
	_state.begin_stage(OBSIDIAN)
	_state.screen = "playing"
	var world := _make_world()
	var arena: Node = world.arena()
	_expect(arena != null and arena.style == "rifts" and arena.portals.is_empty(), "Obsidiana: arena con grietas")
	_expect(world.enemies.is_empty() and arena.rifts_alive() >= 1, "los enemigos esperan a que se abra la grieta")
	var first: Node = arena._rifts[0]
	_expect(first.pending.size() <= arena.RIFT_MAX_PENDING, "cada grieta suelta hasta 3")
	for rift in arena._rifts:
		var distance: float = rift.position.distance_to(world.player.position)
		_expect(distance >= arena.RIFT_MIN_DISTANCE - 1.0 and arena.rect.has_point(rift.position), "la grieta abre lejos del héroe y dentro del mapa (%d)" % int(distance))
	_step_arena(arena, 0.5)
	_expect(world.enemies.is_empty(), "durante el aviso no sale nadie")
	_step_arena(arena, 1.2)
	_expect(world.enemies.size() == 4, "abierta, suelta a sus enemigos (%d)" % world.enemies.size())
	_expect(world.enemies.all(func(e: Node) -> bool: return arena.rect.has_point(e.position)), "dentro de la arena")
	_step_arena(arena, 1.0)
	_expect(arena._rifts.all(func(r: Node) -> bool: return not is_instance_valid(r) or r.is_queued_for_deletion() or r.closing()), "vacías, se cierran")
	for i in 20:
		world.spawn_enemy()
	_expect(arena.rifts_alive() <= arena.RIFT_MAX_LIVE, "no se abren más de 6 grietas a la vez")
	# El jefe abre una grieta grande.
	world.elapsed = 300.0
	world.spawn_boss()
	_expect(arena.boss_arriving() and arena._boss_rift != null and arena._boss_rift.size > arena.RIFT_SIZE * 2.0, "el jefe abre una grieta grande")
	_step_arena(arena, 1.7)
	_expect(is_instance_valid(world.boss) and world.boss.scale.x < 1.0 and not world.boss.is_physics_processing(), "sale de la grieta sin atacar todavía")
	_step_arena(arena, 0.7)
	_expect(not arena.boss_arriving() and world.boss.scale.is_equal_approx(Vector2.ONE) and world.boss.is_physics_processing(), "ya afuera, pelea")
	_expect(world.boss.display_name == "Ojo del Abismo", "el jefe tiene nombre propio")
	_expect(arena._boss_rift.hold_open, "su grieta queda abierta mientras vive")
	var saved_boss: Node = world.boss
	world.enemies.erase(saved_boss)
	saved_boss.free()
	arena._physics_process(0.05)
	_expect(arena._boss_rift == null, "muerto el jefe, la grieta se cierra")
	_drop_world(world)
	_reset_run_state()

func _test_volumen_de_audio() -> void:
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	var ui_bus := AudioServer.get_bus_index("UI")
	_expect(music_bus >= 0 and sfx_bus >= 0 and ui_bus >= 0, "existen los buses de música, efectos e interfaz")
	_state.set_music_volume(0.5)
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(music_bus), linear_to_db(0.5)) and not AudioServer.is_bus_mute(music_bus), "música al 50 %")
	_state.set_effects_volume(0.25)
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(sfx_bus), linear_to_db(0.25)) and is_equal_approx(AudioServer.get_bus_volume_db(ui_bus), linear_to_db(0.25)), "efectos al 25 %, también los de la interfaz")
	_state.set_effects_volume(0.0)
	_expect(AudioServer.is_bus_mute(sfx_bus) and AudioServer.is_bus_mute(ui_bus), "en 0 los efectos quedan en silencio")
	_state.set_music_volume(3.0)
	_expect(is_equal_approx(_state.music_volume, 1.0), "no pasa del 100 %")
	_state.set_effects_volume(0.6)
	_state.load_data(_through_json(_state.save_payload()))
	_expect(is_equal_approx(_state.music_volume, 1.0) and is_equal_approx(_state.effects_volume, 0.6), "los volúmenes se guardan")
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(sfx_bus), linear_to_db(0.6)), "y se aplican al cargar")
	_state.load_data({"music_volume": "roto", "effects_volume": -4})
	_expect(is_equal_approx(_state.music_volume, 1.0) and is_equal_approx(_state.effects_volume, 0.0), "un guardado dañado carga con valores seguros")
	_state.load_data({})
	_expect(is_equal_approx(_state.music_volume, 1.0) and is_equal_approx(_state.effects_volume, 1.0) and not AudioServer.is_bus_mute(sfx_bus), "un guardado viejo arranca al 100 %")
	var modal: Node = load("res://scenes/ui/SettingsModal.tscn").instantiate()
	root.add_child(modal)
	_expect(modal.find_child("MusicVolume", true, false) != null and modal.find_child("EffectsVolume", true, false) != null, "Ajustes muestra los dos volúmenes")
	var slider: HSlider = modal.find_child("EffectsVolume", true, false).find_child("Slider", true, false)
	slider.value = 40.0
	_expect(is_equal_approx(_state.effects_volume, 0.4), "mover el control cambia el volumen")
	root.remove_child(modal)
	modal.free()
	_state.load_data({})

func _test_reloj_por_anuncio() -> void:
	var id: String = _state.HOURGLASS_AD_ID
	_state.hourglass_ad_at = 0.0
	_state.hourglasses = 0
	_expect(not _state.store_offer_ids().has(id), "el reloj por anuncio no es un producto de pago")
	_expect(_state.grant_ad_offer(id) and _state.hourglasses == 1, "ver el anuncio da un reloj")
	_expect(not _state.grant_ad_offer(id) and _state.hourglasses == 1, "y no otro hasta que pasen 2 días")
	_expect(absi(_state.hourglass_ad_seconds_left() - 172800) <= 1, "la espera es de 2 días")
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.hourglass_ad_seconds_left() > 172000, "la espera se guarda")
	_state.hourglass_ad_at -= 172790.0
	_expect(not _state.grant_ad_offer(id), "unos segundos antes todavía no")
	_state.hourglass_ad_at -= 11.0
	_expect(_state.grant_ad_offer(id) and _state.hourglasses == 2, "a los 2 días se puede de nuevo")
	# Reloj suelto: mientras el gratis está disponible no se vende; una vez
	# pedido, se compra con gemas hasta que vuelve el anuncio, y no con Esencia.
	var gems: int = _state.gems
	var essence: int = _state.essence
	var cost: int = _state.HOURGLASS_GEM_COST
	_expect(not _state.has_method("buy_hourglass_with_essence"), "la runa ya no se compra con Esencia")
	_state.hourglass_ad_at = 0.0
	_state.gems = cost * 3
	_expect(not _state.buy_hourglass_with_gems() and _state.hourglasses == 2 and _state.gems == cost * 3, "con el gratis disponible no se vende por gemas")
	_expect(_state.grant_ad_offer(id) and _state.hourglasses == 3, "se pide el gratis")
	_expect(_state.buy_hourglass_with_gems() and _state.hourglasses == 4 and _state.gems == cost * 2 and _state.essence == essence, "después se compra con gemas, sin tocar la Esencia")
	_expect(_state.buy_hourglass_with_gems() and _state.hourglasses == 5 and _state.gems == cost, "y se puede repetir")
	_state.gems = cost - 1
	_expect(not _state.buy_hourglass_with_gems() and _state.hourglasses == 5 and _state.gems == cost - 1, "sin gemas suficientes no se compra")
	_state.hourglass_ad_at -= 172801.0
	_state.gems = cost
	_expect(not _state.buy_hourglass_with_gems() and _state.gems == cost, "al volver el anuncio deja de venderse")
	_state.gems = gems
	_state.hourglasses = 2
	_state.hourglass_ad_at += 999999.0
	_state._check_period_resets()
	_expect(_state.hourglass_ad_seconds_left() <= 259200, "una espera de otra fecha se alarga un día como mucho")
	_state.hourglass_ad_at = 0.0
	_state.hourglasses = 0

func _test_regalo_diario() -> void:
	var before := {"gold": _state.gold, "gems": _state.gems, "essence": _state.essence}
	_state.energy = 5
	_state.hourglasses = 0
	_state.login_claims = 0
	_state.login_last_day = -1
	_expect(_state.LOGIN_REWARDS.size() == 7, "la semana tiene 7 regalos")
	_expect(_state.LOGIN_REWARDS[0].kind == "hourglass", "el día 1 es el reloj de arena")
	var totals := {"hourglass": 0, "coin": 0, "energy": 0, "essence": 0, "gems": 0}
	for day in 7:
		_expect(_state.can_claim_login() and _state.login_claimed_this_week() == day, "día %d disponible" % (day + 1))
		var reward: Dictionary = _state.claim_login()
		_expect(reward == _state.LOGIN_REWARDS[day], "entrega el regalo del día %d" % (day + 1))
		totals[str(reward.kind)] += int(reward.amount)
		_expect(_state.claim_login().is_empty() and _state.login_claimed_this_week() == day + 1, "uno solo por día")
		_state.login_last_day -= 1 + day # pasan uno o varios días: no se pierde el lugar
	_expect(_state.hourglasses == totals["hourglass"] and _state.gold == before["gold"] + totals["coin"] and _state.gems == before["gems"] + totals["gems"]
		and _state.essence == before["essence"] + totals["essence"] and _state.energy == 5 + totals["energy"], "todo lo entregado llega a la cuenta")
	_expect(_state.login_claimed_this_week() == 0 and _state.claim_login().kind == "hourglass", "después del día 7 empieza otra semana")
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.login_claims == 8 and not _state.can_claim_login(), "reclamar se guarda")
	_state.login_last_day += 400
	_state._check_period_resets()
	_expect(not _state.can_claim_login() and _state.login_last_day == _clock.today() + 1, "un regalo con fecha futura espera un día como mucho")
	_expect(load("res://scripts/ui/LoginModal.gd").can_instantiate(), "la ventana del regalo compila")
	_state.gold = before["gold"]
	_state.gems = before["gems"]
	_state.essence = before["essence"]
	_state.energy = _state.MAX_ENERGY
	_state.hourglasses = 0

## Un GameClock propio sobre un teléfono de mentira: `phone` tiene su fecha y
## los segundos desde que se encendió.
func _make_clock(phone: Dictionary, outlives := true) -> Node:
	var clock: Node = load("res://scripts/systems/game_clock.gd").new()
	clock.wall = func() -> float: return phone.date
	clock.ticks = func() -> float: return phone.on
	clock.ticks_outlive_app = outlives
	clock.restore(null)
	return clock

func _test_reloj_confiable() -> void:
	var hour := 3600.0
	var day := 24.0 * hour
	var start := 1800000000.0
	var phone := {"date": start, "on": 1000.0}
	var clock := _make_clock(phone)
	_expect(clock.now() == start, "la primera vez usa la fecha del teléfono")
	clock.confirm(start + 5.0)
	_expect(clock.now() == start + 5.0, "la hora de internet manda")
	phone.date += 10.0 * day
	phone.on += hour
	_expect(clock.now() == start + 5.0 + hour, "adelantar la fecha con el juego abierto no hace nada")
	var saved: Dictionary = _through_json(clock.snapshot())
	phone.on += 2.0 * day
	clock.restore(saved)
	_expect(is_equal_approx(clock.now(), start + 5.0 + hour + 2.0 * day), "cerrado y sin internet cuenta el tiempo real, no la fecha")
	# Reinicio del teléfono: solo queda la fecha, con un día de crédito.
	saved = _through_json(clock.snapshot())
	var before: float = clock.now()
	phone.on = 20.0
	phone.date = before + 5.0 * hour
	clock.restore(saved)
	_expect(is_equal_approx(clock.now(), before + 5.0 * hour), "tras reiniciar se cree en la fecha")
	saved = _through_json(clock.snapshot())
	phone.on = 10.0
	phone.date = before + 30.0 * day
	clock.restore(saved)
	_expect(is_equal_approx(clock.now(), before + day), "pero en total hasta un día por delante")
	_expect(clock.needs_connection(), "y avisa que falta conexión")
	saved = _through_json(clock.snapshot())
	phone.on = 5.0
	clock.restore(saved)
	_expect(is_equal_approx(clock.now(), before + day), "reiniciar otra vez no da más")
	phone.date = before - 90.0 * day
	clock.restore(saved)
	_expect(is_equal_approx(clock.now(), before + day), "atrasar la fecha no la hace retroceder")
	phone.on += hour
	_expect(is_equal_approx(clock.now(), before + day + hour), "y el tiempo sigue corriendo")
	clock.confirm(before + 2.0 * hour)
	_expect(clock.now() == before + 2.0 * hour and not clock.needs_connection(), "al conectarse vuelve a la hora real")
	for broken in ["x", {}, {"time": "x", "ticks": 1, "credit": 1}, {"time": -5, "ticks": 1, "credit": 1}]:
		clock.restore(broken)
		_expect(clock.now() == phone.date, "un dato dañado se ignora")
	clock.free()
	# Sin el contador de Android, al volver a abrir solo queda la fecha.
	phone = {"date": start, "on": 50.0}
	clock = _make_clock(phone, false)
	saved = _through_json(clock.snapshot())
	phone.on = 90.0
	phone.date += 3.0 * day
	clock.restore(saved)
	_expect(is_equal_approx(clock.now(), start + day), "sin contador también hay un día como mucho")
	_expect(clock.parse_http_date(" Thu, 24 Dec 2026 17:00:52 GMT") == 1798131652.0, "lee la fecha de internet")
	for text in ["", "ayer", "Thu, 24 Foo 2026 17:00:52 GMT", "Thu, 24 Dec 2026 17:00 GMT", "Thu, 01 Jan 1970 00:00:00 GMT", "Thu, 24 Dec 2026 a:b:c GMT"]:
		_expect(clock.parse_http_date(text) == 0.0, "fecha inválida: '%s'" % text)
	var phone_day := {"date": 1798092000.0 - 1.0, "on": 0.0} # 24-12-2026 05:59:59 UTC
	clock.free()
	clock = _make_clock(phone_day)
	var first: int = clock.today()
	phone_day.on += 1.0
	_expect(clock.today() == first + 1, "el día cambia a las 06:00 UTC")
	clock.free()

## Un día cobrado por adelantado se descuenta al volver la hora real.
func _test_reloj_adelantado() -> void:
	_reset_run_state()
	var before: Dictionary = _through_json(_state.save_payload())
	var real: float = _clock.now()
	var day := 86400.0
	var id := str(CATACOMBS.id)
	var ready := func() -> Array:
		_state._check_period_resets()
		return [_state.can_claim_login(), _state._is_free_offer_available("coin_0"), _state.can_enter_dungeon_today(id), _state.hourglass_ad_seconds_left() <= 0, _state.claimed_daily_missions.is_empty()]
	var claim := func() -> void:
		_state.claim_login()
		_state.buy_coin_offer(0)
		_state.dungeon_entry_day[id] = _clock.today()
		_state.hourglass_ad_at = _clock.now()
		_state.claimed_daily_missions = ["x"]
	_state.load_data({"daily_reset_at": real, "weekly_reset_at": real})
	_state._check_period_resets()
	claim.call()
	_expect(ready.call() == [false, false, false, false, false], "hoy ya está todo cobrado")
	_clock.confirm(real + day + 1.0)
	_expect(ready.call() == [true, true, true, false, true], "un día adelante se cobra otra vez")
	claim.call()
	_clock.confirm(real)
	_expect(ready.call() == [false, false, false, false, false], "al volver la hora real no se repite")
	_clock.confirm(real + day + 0.5)
	_expect(ready.call() == [false, false, false, false, false], "el día adelantado llega ya cobrado")
	_clock.confirm(real + 2.0 * day + 2.0)
	_expect(ready.call() == [true, true, true, false, true], "y al siguiente todo sigue normal")
	# Energía: lo recuperado por adelantado se espera después.
	_clock.confirm(real)
	_state.energy = 0
	_state.energy_timestamp = real
	_clock.confirm(real + day)
	_state.refresh_energy()
	_expect(_state.energy == _state.MAX_ENERGY, "un día adelante llena la energía")
	_clock.confirm(real)
	_state.current_stage_context = {}
	_state.start_run()
	var spent: int = _state.energy
	var refill: float = _state.MAX_ENERGY * _state.ENERGY_INTERVAL
	_expect(_state.seconds_until_next_energy() >= int(refill), "gastarla no borra la espera")
	_clock.confirm(real + refill - 1.0)
	_state.refresh_energy()
	_expect(_state.energy == spent, "no se recupera mientras tanto")
	_clock.confirm(real + refill + _state.ENERGY_INTERVAL + 1.0)
	_state.refresh_energy()
	_expect(_state.energy == spent + 1, "la espera es como mucho una recarga completa")
	# La hora viaja en el guardado: reabrir con la fecha adelantada da un día.
	_use_test_save()
	_clock.confirm(real - 10.0 * day)
	_state.save()
	_state.load_save()
	_expect(absf(_clock.now() - (real - 9.0 * day)) < 60.0, "al reabrir se avanza un día como mucho")
	_state.save()
	_state.load_save()
	_expect(absf(_clock.now() - (real - 9.0 * day)) < 60.0, "y reabrir otra vez no da otro")
	_restore_real_save()
	_clock.confirm(real)
	_state.load_data(before)
	_reset_run_state()

func _test_reloj_en_partida() -> void:
	_reset_run_state()
	_state.hourglasses = 1
	_state.use_hourglass()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var told: Array = []
	world.announced.connect(func(text, _color): told.append(text))
	world._process(0.0)
	_expect(is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(world.clock_speed(), 2.0), "con el reloj corre el tiempo de la partida, no la acción")
	_state.screen = "playing"
	var clock_before: float = world.elapsed
	world._physics_process(1.0)
	_expect(is_equal_approx(world.elapsed - clock_before, 2.0), "un segundo real son dos de partida")
	world.elapsed = 895.0
	for i in 2:
		world._physics_process(1.0)
	_expect(not world.boss_spawned and is_equal_approx(world.elapsed, 899.0), "a x2 el jefe todavía no sale a los 14:59")
	world._physics_process(1.0)
	_expect(world.boss_spawned and world.elapsed >= 900.0, "a x2 el jefe sale cuando el reloj marca 15:00")
	told.clear() # the boss and élite announcements
	for screen in ["paused", "level_up"]:
		_state.screen = screen
		clock_before = world.elapsed
		world._process(0.0)
		world._physics_process(1.0)
		_expect(is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(world.elapsed, clock_before), "en %s el reloj se detiene" % screen)
	_state.screen = "playing"
	var reduce: bool = _state.reduce_motion
	_state.reduce_motion = false
	world._hit_stop_ready_at = 0
	world.hit_stop(0.02)
	world._process(0.0)
	_expect(Engine.time_scale < 0.1, "el golpe fuerte sigue congelando la imagen")
	await create_timer(0.1, true, false, true).timeout
	_expect(is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(world.clock_speed(), 2.0), "y después sigue a velocidad normal con el reloj ×2")
	_state.reduce_motion = reduce
	_expect(told.is_empty(), "no avisa mientras dura")
	_drop_world(world)
	# En una mazmorra el reloj sigue corriendo, pero no acelera.
	_reset_run_state()
	_state.current_stage_context = {"type": "dungeon", "index": 1, "chapter": 1, "modifier": "swarm"}
	world = _make_world()
	world.announced.connect(func(text, _color): told.append(text))
	world._process(0.0)
	_expect(is_equal_approx(world.clock_speed(), 1.0) and _state.run_boost_seconds_left() == 0, "una mazmorra no se acelera")
	_expect(_state.hourglass_seconds_left() > 0 and told.is_empty(), "y el reloj sigue corriendo sin avisos")
	_drop_world(world)
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	world = _make_world()
	world.announced.connect(func(text, _color): told.append(text))
	world._process(0.0)
	_expect(is_equal_approx(world.clock_speed(), 2.0), "la campaña después de la mazmorra sí va a x2")
	_state.hourglass_ends_at = 0.0
	world._process(0.0)
	world._process(0.0)
	_expect(is_equal_approx(world.clock_speed(), 1.0) and told.size() == 1, "al agotarse vuelve a x1 y avisa una vez")
	_state.hourglass_ends_at = _clock.now() + 60.0
	world._process(0.0)
	_drop_world(world)
	_expect(is_equal_approx(Engine.time_scale, 1.0), "salir de la partida deja los menús a velocidad normal")
	_state.hourglass_ends_at = 0.0
	_reset_run_state()

## Same kills with and without the hourglass: double pay for regular kills,
## same for élites, so a run in half the time is worth the same.
func _kill_batch(boosted: bool) -> Dictionary:
	_reset_run_state()
	_state.hourglass_ends_at = (_clock.now() + 600.0) if boosted else 0.0
	_state.begin_stage(STAGE_ONE)
	_state.screen = "playing"
	var world := _make_world()
	world._process(0.0)
	for orb in world.orbs.duplicate():
		world.orbs.erase(orb)
		orb.free()
	var normal_kills := 40
	for i in normal_kills:
		var enemy: Node = world._spawn_enemy_at(Vector2(300 + i * 3, 0), 0)
		# Per kill: a doubled drop rolls more dice, which would shift the rest.
		seed(1234 + i)
		world._on_enemy_killed(enemy)
	var elite: Node = world._spawn_enemy_at(Vector2(0, 300), 0, 1)
	world._on_enemy_killed(elite)
	var xp := 0
	var gold := 0
	for orb in world.orbs:
		if orb.is_gold:
			gold += orb.value
		else:
			xp += orb.value
	var out := {"xp": xp, "gold": gold, "reward_kills": world.reward_kills(), "kills": world.kills,
		"report": world._run_report()["kills"], "pickups": world.pickups.size(), "speed": Engine.time_scale}
	world.suspend()
	var saved: Dictionary = _through_json(_state.active_run)
	_drop_world(world)
	_state.active_run = saved
	var resumed := _make_world(_state.prepare_resume())
	out["resumed_reward_kills"] = resumed.reward_kills()
	_drop_world(resumed)
	_state.hourglass_ends_at = 0.0
	_reset_run_state()
	return out

func _test_reloj_misma_recompensa() -> void:
	var normal := _kill_batch(false)
	var boosted := _kill_batch(true)
	_expect(normal["kills"] == boosted["kills"] and boosted["kills"] == 41, "las bajas reales se cuentan igual")
	_expect(boosted["reward_kills"] == 2 * 40 + 1 and normal["reward_kills"] == 41, "con reloj cada baja común cuenta doble para premios (el élite, una)")
	_expect(boosted["report"] == boosted["reward_kills"], "las misiones y récords reciben las bajas dobles")
	_expect(boosted["resumed_reward_kills"] == boosted["reward_kills"], "las bajas dobles se guardan con la partida")
	_expect(int(boosted["xp"]) == 2 * (int(normal["xp"]) - 6) + 6, "experiencia doble por baja común (%d contra %d)" % [boosted["xp"], normal["xp"]])
	_expect(int(boosted["gold"]) > int(normal["gold"]) and is_equal_approx(boosted["speed"], 1.0), "más oro por baja, a velocidad normal")

# --- Experiencia ----------------------------------------------------------------

func _test_experiencia() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._run_upgrades = {}
	world._equip = {}
	var table := {1: 15.0, 2: 10.0, 3: 10.0, 4: 8.0, 5: 6.0, 6: 5.0, 7: 4.0, 8: 3.0, 9: 3.0, 10: 2.0, 11: 2.0, 12: 1.5, 14: 1.5, 15: 0.75, 19: 0.75, 20: 0.4, 60: 0.4}
	for hero_level in table:
		for tier in 3:
			world.level = hero_level
			world.xp = 0
			# Se recoge desde el suelo, como en la partida.
			world.spawn_xp(Vector2(400, 0), tier)
			var orb: Node = world.orbs.back()
			_expect(orb.tier == tier, "la gema conserva su color")
			orb.collected = true
			orb.free()
			var percent: float = float(table[hero_level]) * [1, 6, 12][tier]
			if percent < 100.0:
				_expect(world.level == hero_level and world.xp == int(round(percent * world.XP_PER_LEVEL / 100.0)), "nivel %d, gema %d: %s %%" % [hero_level, tier, str(percent)])
			else:
				_expect(world.level == hero_level + 1, "nivel %d, gema %d: sube un nivel" % [hero_level, tier])
	# 7 celestes llenan el nivel 1 (105 %); las 5 restantes valen 10 % en el 2.
	world.level = 1
	world.xp = 0
	world.pending_levels = 0
	world.collect_gem(12)
	_expect(world.level == 2 and world.xp == 5500, "lo que sobra cuenta con el porcentaje del nivel nuevo")
	world.level = 15
	world.xp = 0
	world._run_upgrades = {"growth": 1}
	world.collect_gem(1)
	_expect(world.xp == 78, "el bono de experiencia se nota aunque la gema dé 0,75 %")
	world.level = 20
	world.xp = 0
	world.collect_gem(1)
	_expect(world.xp == 42, "y aunque dé 0,4 %")
	# Una partida completa junta unas 2000 gemas celestes: sin bonos llega a
	# cerca del nivel 23 (la gema dorada suma aparte).
	world._run_upgrades = {}
	world.level = 1
	world.xp = 0
	world.collect_gem(2000)
	world.pending_levels = 0
	_expect(world.level >= 22 and world.level <= 24, "2000 gemas dan el nivel %d (entre 22 y 24)" % world.level)
	_drop_world(world)
	_reset_run_state()

## Gemas doradas entre las que sueltan 1500 enemigos comunes.
func _golden_drops(world: Node) -> int:
	seed(7)
	var enemy: Node = world._spawn_enemy_at(Vector2(400, 0), 0)
	var golden := 0
	for i in 1500:
		world._on_enemy_killed(enemy)
		for orb in world.orbs.duplicate():
			golden += int(orb.tier == 2)
			orb.free()
		world.orbs.clear()
		for pickup in world.pickups.duplicate():
			pickup.free()
		world.pickups.clear()
	return golden

## La dorada sale de enemigos comunes solo después de matar al mini-jefe.
func _test_gema_dorada() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._on_enemy_killed(world._spawn_enemy_at(Vector2(400, 0), 0, 1))
	_expect(world._elite_kills == 1 and _golden_drops(world) == 0, "con un élite todavía no salen doradas")
	world._on_enemy_killed(world._spawn_enemy_at(Vector2(400, 0), 0, 2))
	_expect(world.orbs.any(func(orb): return orb.tier == 2), "el mini-jefe suelta una dorada")
	var golden := _golden_drops(world)
	# 1500 x 85 % x 3 % = 38 de promedio.
	_expect(golden >= 20 and golden <= 60, "después salen de los comunes (%d de 1500)" % golden)
	var saved: Dictionary = _through_json(world.capture_snapshot())
	_drop_world(world)
	_reset_run_state()
	_state.active_run = saved
	var resumed := _make_world(_state.prepare_resume())
	_expect(resumed._miniboss_kills == 1, "y siguen saliendo al reanudar la partida")
	_drop_world(resumed)
	_reset_run_state()

## Una partida guardada antes del cambio guardaba puntos: se convierte.
func _test_experiencia_guardada() -> void:
	_reset_run_state()
	var world := _busy_world()
	var old: Dictionary = _through_json(world.capture_snapshot())
	_drop_world(world)
	_reset_run_state()
	old["world"]["level"] = 4
	old["world"]["xp"] = 61
	old["world"]["xp_needed"] = 122
	old["orbs"] = [
		{"pos": [400, 0], "value": 10, "gold": false, "mag": false, "tier": 0},
		{"pos": [400, 0], "value": 30, "gold": false, "mag": false, "tier": 0},
		{"pos": [400, 0], "value": 100, "gold": false, "mag": false, "tier": 1},
		{"pos": [400, 0], "value": 320, "gold": false, "mag": false, "tier": 2},
		{"pos": [400, 0], "value": 6, "gold": true, "mag": false, "tier": 0},
	]
	_state.active_run = old
	var resumed := _make_world(_state.prepare_resume())
	_expect(resumed.level == 4 and resumed.xp == 5000, "la barra vuelve a la misma altura (mitad)")
	_expect(resumed.orbs.map(func(o): return o.value) == [1, 3, 6, 12, 6], "las gemas viejas se convierten y las monedas no cambian")
	_drop_world(resumed)
	_reset_run_state()

func _test_ad_offers() -> void:
	var id := str(_state.COIN_OFFERS[1].id)
	var key: String = _state.ad_offer_key("coin", 1)
	var had: bool = _state.claimed_free_offers.has(key)
	_state.claimed_free_offers.erase(key)
	var before: int = _state.gold
	_expect(_state.is_ad_offer_pending(id), "la oferta con anuncio empieza pendiente")
	_expect(_state.grant_ad_offer(id), "ver el anuncio la entrega")
	_expect(_state.gold == before + int(_state.COIN_OFFERS[1].amount), "entrega la cantidad del catálogo")
	_expect(not _state.grant_ad_offer(id), "el anuncio solo sirve una vez por día")
	_expect(_state.gold == before + int(_state.COIN_OFFERS[1].amount), "y no vuelve a entregar")
	_state.gold = before
	if not had:
		_state.claimed_free_offers.erase(key)

## Las ofertas gratis y las de anuncio vuelven al cambiar el día.
func _test_ofertas_gratis_diarias() -> void:
	var claimed: Array = _state.claimed_free_offers
	var before := {"gold": _state.gold, "energy": _state.energy, "day": _state.free_offers_day}
	var ads := [str(_state.COIN_OFFERS[1].id), str(_state.ENERGY_OFFERS[1].id)]
	_state.claimed_free_offers = []
	_state._check_period_resets()
	var today: int = _clock.today()
	_expect(_state.free_offers_day == today, "las ofertas quedan anotadas en el día de hoy")
	for day in 2:
		_state.energy = 0
		_expect(_state.buy_coin_offer(0) and _state.buy_energy_offer(0), "día %d: monedas y energía gratis" % day)
		_expect(not _state.buy_coin_offer(0) and not _state.buy_energy_offer(0), "día %d: una sola vez" % day)
		for id in ads:
			_expect(_state.is_ad_offer_pending(id) and _state.grant_ad_offer(id) and not _state.is_ad_offer_pending(id), "día %d: %s con anuncio, una vez" % [day, id])
		_state._check_period_resets()
		_expect(_state.claimed_free_offers.size() == 4, "el mismo día no se reinician")
		_state.load_data(_through_json(_state.save_payload()))
		_state._check_period_resets()
		_expect(_state.claimed_free_offers.size() == 4 and _state.free_offers_day == today, "ni al cerrar y abrir el juego")
		_state.free_offers_day = today - 1
		_state._check_period_resets()
		_expect(_state.claimed_free_offers.is_empty() and _state.free_offers_day == today, "al día siguiente vuelven las cuatro")
	# El reloj del teléfono atrasado no las regala ni las traba.
	_state.claimed_free_offers = ["coin_0"]
	_state.free_offers_day = today + 5
	_state._check_period_resets()
	_expect(_state.claimed_free_offers == ["coin_0"] and _state.free_offers_day == today + 1, "atrasar el reloj no las reinicia ni las traba más de un día")
	# Un guardado de antes, sin el día anotado, las recupera al abrir.
	var old: Dictionary = _through_json(_state.save_payload())
	old.erase("free_offers_day")
	_state.load_data(old)
	_state._check_period_resets()
	_expect(_state.claimed_free_offers.is_empty(), "un guardado anterior recupera las ofertas")
	_state.claimed_free_offers = claimed
	_state.free_offers_day = before.day
	_state.gold = before.gold
	_state.energy = before.energy

func _slot_event(slot: EquipmentSlot, at: Vector2, down: Variant = null) -> void:
	var event: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
	if down != null:
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
	event.global_position = at
	slot.gui_input.emit(event)

## El detalle se abre al soltar el dedo, y arrastrar no cuenta como toque.
func _test_toque_en_casillero() -> void:
	var slot := EquipmentSlot.new()
	var taps := [0]
	slot.pressed.connect(func(): taps[0] += 1)
	_slot_event(slot, Vector2(100, 100), true)
	_expect(taps[0] == 0, "apoyar el dedo no abre nada")
	_slot_event(slot, Vector2(103, 104))
	_slot_event(slot, Vector2(103, 104), false)
	_expect(taps[0] == 1, "soltarlo en el lugar abre el detalle")
	_slot_event(slot, Vector2(100, 100), true)
	_slot_event(slot, Vector2(100, 160))
	_slot_event(slot, Vector2(100, 160), false)
	_expect(taps[0] == 1, "arrastrar no abre el detalle")
	_slot_event(slot, Vector2(100, 100), true)
	_slot_event(slot, Vector2(100, 160))
	_slot_event(slot, Vector2(100, 100))
	_slot_event(slot, Vector2(100, 100), false)
	_expect(taps[0] == 1, "tampoco si vuelve al punto de partida")
	_slot_event(slot, Vector2(100, 100), false)
	_expect(taps[0] == 1, "ni soltar sin haber apoyado")
	slot.free()

func _test_cantidad_visible() -> void:
	var theme: GDScript = load("res://scripts/ui/UiTheme.gd")
	for pair in [[0, "0"], [1085, "1085"], [99999, "99999"], [100000, "100K"], [199999, "199K"], [999999, "999K"], [1190000, "1.1M"], [250000000, "250M"]]:
		_expect(theme.amount_text(pair[0]) == pair[1], "%d se muestra como %s" % pair)

# --- Misiones ------------------------------------------------------------------

func _test_missions() -> void:
	var daily: Array = _state.daily_missions()
	var expected := 0
	for tier in _state.DAILY_SLOTS:
		expected += int(_state.DAILY_SLOTS[tier])
	_expect(daily.size() == expected, "el día trae %d misiones" % expected)
	var ids := {}
	var points := 0
	for mission in daily:
		ids[str(mission.id)] = true
		points += int(mission.points)
	_expect(ids.size() == daily.size(), "las misiones del día no se repiten")
	_expect(points == _state.ACTIVITY_MAX, "las misiones del día suman %d puntos de actividad" % _state.ACTIVITY_MAX)
	var weekly_points := 0
	for mission in _state.WEEKLY_MISSIONS:
		weekly_points += int(mission.points)
	_expect(weekly_points == _state.ACTIVITY_MAX, "las semanales suman %d puntos" % _state.ACTIVITY_MAX)
	for weekly: Dictionary in _state.WEEKLY_MISSIONS:
		var kind := str(weekly.type).trim_prefix("weekly_")
		for entry: Dictionary in _state.DAILY_POOL:
			if str(entry.type).trim_prefix("daily_") == kind:
				_expect(int(weekly.target) >= int(entry.target) * 7, "%s pide más que una semana de %s" % [weekly.id, entry.id])
	for milestones in [_state.DAILY_MILESTONES, _state.WEEKLY_MILESTONES]:
		var last := 0
		for milestone in milestones:
			_expect(int(milestone.threshold) > last and int(milestone.threshold) <= _state.ACTIVITY_MAX, "cofre de actividad alcanzable (%d)" % int(milestone.threshold))
			last = int(milestone.threshold)
	_expect(not _state.claim_mission("mision_inexistente"), "una misión desconocida no se reclama")
	_test_claim_all_chests(daily)

## Tocar el último cofre listo abre todos los listos, una sola vez cada uno.
func _test_claim_all_chests(daily: Array) -> void:
	var saved_missions: Array = _state.claimed_daily_missions.duplicate()
	var saved_chests: Array = _state.claimed_daily_milestones.duplicate()
	var saved_gold: int = _state.gold
	var saved_gems: int = _state.gems
	var saved_essence: int = _state.essence
	# 60 puntos: los cofres de 20, 40 y 60 quedan listos.
	var ids: Array = []
	var points := 0
	for mission in daily:
		if points >= 60:
			break
		ids.append(str(mission.id))
		points += int(mission.points)
	_state.claimed_daily_missions = ids
	_state.claimed_daily_milestones = []
	var ready: Array = _state.claimable_milestones("daily")
	var expected_gold := 0
	var expected_gems := 0
	for milestone in _state.DAILY_MILESTONES:
		if ready.has(int(milestone.threshold)):
			expected_gold += int(milestone.gold)
			expected_gems += int(milestone.gems)
	_expect(ready.size() >= 2, "con %d puntos hay varios cofres listos" % _state.activity_points("daily"))
	var gold_before: int = _state.gold
	var gems_before: int = _state.gems
	_expect(_state.claim_all_milestones("daily") == ready.size(), "reclamar todos abre cada cofre listo")
	_expect(_state.gold == gold_before + expected_gold and _state.gems == gems_before + expected_gems, "entrega la suma de sus recompensas")
	_expect(_state.claimable_milestones("daily").is_empty(), "no queda ningún cofre listo")
	_expect(_state.claim_all_milestones("daily") == 0 and _state.gold == gold_before + expected_gold, "repetir no entrega de nuevo")
	_state.claimed_daily_missions = saved_missions
	_state.claimed_daily_milestones = saved_chests
	_state.gold = saved_gold
	_state.gems = saved_gems
	_state.essence = saved_essence

# --- Mejoras permanentes ---------------------------------------------------------

func _test_upgrades() -> void:
	var catalogue = load("res://scripts/data/upgrade_catalog.gd")
	var id := str(catalogue.UPGRADES[0].id)
	var stored: Dictionary = _state.upgrade_levels.duplicate() if "upgrade_levels" in _state else {}
	var gold_before: int = _state.gold
	var level: int = _state.get_upgrade_level(id)
	if level >= catalogue.max_level(id):
		_expect(not _state.buy_upgrade(id), "una mejora al máximo no se compra")
		return
	var cost: int = catalogue.cost(id, level)
	_state.gold = cost - 1
	_expect(not _state.buy_upgrade(id), "sin oro suficiente no se compra")
	_expect(_state.get_upgrade_level(id) == level, "y el nivel no cambia")
	_state.gold = cost
	_expect(_state.buy_upgrade(id), "con el oro justo se compra")
	_expect(_state.gold == 0, "descuenta el costo exacto")
	_expect(_state.get_upgrade_level(id) == level + 1, "y sube un nivel")
	_expect(catalogue.cost(id, level + 1) > cost, "el siguiente nivel cuesta más")
	_expect(not _state.buy_upgrade("mejora_inexistente"), "una mejora desconocida se rechaza")
	_state.gold = gold_before
	if "upgrade_levels" in _state:
		_state.upgrade_levels = stored

## El árbol: tres ramas independientes; una mejora se abre cuando todas las
## que tiene conectadas arriba tienen un nivel.
func _test_upgrade_tree() -> void:
	_expect(load("res://scripts/ui/PermanentUpgradesScreen.gd").can_instantiate(), "la pantalla de Progreso compila")
	var catalogue = load("res://scripts/data/upgrade_catalog.gd")
	var ids: Array = []
	for branch in catalogue.BRANCHES:
		var places := {}
		for id in branch.nodes:
			var node: Array = branch.nodes[id]
			ids.append(id)
			places[Vector2(node[0], node[1])] = true
			_expect(node[0] <= branch.columns - 1, "%s entra en su rama" % id)
			for parent in node[2]:
				_expect(branch.nodes.has(parent) and branch.nodes[parent][1] < node[1], "%s cuelga de una de arriba de su misma rama" % id)
		_expect(places.size() == branch.nodes.size(), "no hay dos mejoras en el mismo lugar (%s)" % branch.name)
	_expect(ids.size() == catalogue.UPGRADES.size(), "el árbol tiene todas las mejoras, sin repetir")
	for entry in catalogue.UPGRADES:
		_expect(str(entry.id) in ids, "está en el árbol: %s" % entry.id)
		_expect(catalogue.icon(entry.id) != null, "tiene ícono: %s" % entry.id)
	var gold_before: int = _state.gold
	var levels := {}
	for id in ids:
		levels[id] = _state.get_upgrade_level(id)
		_state.set_upgrade_level(id, 0)
	_state.gold = 1000000
	for branch in catalogue.BRANCHES:
		for id in branch.nodes:
			for parent in branch.nodes[id][2]:
				_state.set_upgrade_level(parent, 0)
				_expect(not _state.buy_upgrade(id) and _state.get_upgrade_level(id) == 0, "sin %s no se compra %s" % [parent, id])
				_state.set_upgrade_level(parent, 1)
			_expect(_state.buy_upgrade(id), "con lo de arriba se compra %s, sin mirar las otras ramas" % id)
	_state.set_upgrade_level("regen", 0)
	_expect(_state.is_upgrade_unlocked("invuln"), "una mejora que ya se tiene sigue abierta")
	for id in ids:
		_state.set_upgrade_level(id, levels[id])
	_state.gold = gold_before

## Las mejoras que se dividieron en dos (imán, cazajefes) y las de elemento.
func _test_mejoras_divididas() -> void:
	var before: Dictionary = _through_json(_state.save_payload())
	var old: Dictionary = before.duplicate(true)
	old.erase("upgrades_version")
	old["permanent_upgrades"] = {"magnet": 2, "boss_damage": 1}
	_state.load_data(old)
	_expect(_state.get_upgrade_level("magnet") == 0 and _state.get_upgrade_level("magnet_gold") == 0, "un guardado viejo empieza el árbol de cero")
	var fresh: Dictionary = _through_json(_state.save_payload())
	fresh["permanent_upgrades"] = {"magnet": 2}
	_state.load_data(fresh)
	_expect(_state.get_upgrade_level("magnet_gold") == 0, "uno nuevo no regala la otra mitad")
	_state.load_data(before)
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._equip = {}
	world._run_upgrades = {}
	var crit: float = world.crit_multiplier()
	world._run_upgrades = {"magnet": 1, "magnet_gold": 3, "crit_damage": 2, "fire_damage": 3}
	_expect(is_equal_approx(world.pickup_radius(), 100.0) and is_equal_approx(world.pickup_radius("magnet_gold"), 140.0), "cada imán tiene su radio")
	_expect(is_equal_approx(world.crit_multiplier(), crit + 0.2) and is_zero_approx(world.crit_chance()), "Daño crítico no cambia la probabilidad")
	_expect(is_equal_approx(world.element_multiplier("fire"), 1.24) and is_equal_approx(world.element_multiplier("ice"), 1.0) and is_equal_approx(world.element_multiplier(""), 1.0), "Fuego solo sube el fuego")
	_expect(AbilityCatalog.element("meteor", false) == "fire" and AbilityCatalog.element("slash", false) == "", "cada habilidad tiene su elemento")
	_expect(AbilityCatalog.element("arma:variante_13", false) == "" and AbilityCatalog.element("arma:variante_13", true) == "electric", "los puños son eléctricos al evolucionar")
	world._run_upgrades = {"boss_damage": 3, "elite_damage": 1, "fire_damage": 3}
	var dealt := func(tier: int, boss: bool, source: String) -> int:
		var enemy: Node2D = world._spawn_enemy_at(world.player.position + Vector2(300, 0), 0)
		enemy.elite_tier = tier
		enemy.is_boss = boss
		enemy.max_hp = 100000
		enemy.hp = 100000
		world._apply_damage(enemy, 100, false, false, source)
		var lost: int = 100000 - int(enemy.hp)
		enemy.is_boss = false
		world.enemies.erase(enemy)
		enemy.queue_free()
		return lost
	_expect(dealt.call(0, false, "slash") == 100, "un enemigo común recibe el daño normal")
	_expect(dealt.call(1, false, "slash") == 110, "Cazaélites sube el daño a élites")
	_expect(dealt.call(2, false, "slash") == 130 and dealt.call(0, true, "slash") == 130, "Cazajefes, a mini-jefes y jefes")
	_expect(dealt.call(0, false, "fire") == 124, "Fuego sube el daño de Aura Ígnea")
	_drop_world(world)
	_reset_run_state()

# --- Idioma --------------------------------------------------------------------

func _test_translation() -> void:
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("es")
	_expect(str(TranslationServer.translate("JUGAR")) == "JUGAR", "en español se muestra el texto original")
	TranslationServer.set_locale("en")
	var cases := {
		"JUGAR": "PLAY",
		"Misiones": "Missions",
		"NIVEL 7": "LEVEL 7",
		"Elimina 150 enemigos": "Defeat 150 enemies",
		"02:13  ·  41 BAJAS": "02:13  ·  41 KILLS",
		"CAMBIAR (2)": "REROLL (2)",
		"+12% Crítico": "+12% Crit",
		"MEJORAR\n120 oro · 8 Esencia": "UPGRADE\n120 gold · 8 Essence",
		"Hace 3 días": "3 days ago",
		"· Nv.1/5  ·  ✓ ÁREA": "· Lv.1/5  ·  ✓ AREA",
		"Tienes 1 de 3. Te faltan 2 más iguales.": "You have 1 of 3. You need 2 more.",
		"VAELOR": "VAELOR",
		"Primero consigue: Escudos, Movilidad": "Get first: Shields, Mobility",
		"12 / 30": "12 / 30",
		# Partida guardada: tarjeta de Inicio, pausa y confirmaciones.
		"07:32  ·  NV. 8": "07:32  ·  LV. 8",
		"CRIPTAS DEL VACÍO · 07:32": "CRYPTS OF THE VOID · 07:32",
		"GUARDAR Y SALIR": "SAVE & QUIT",
		"ABANDONAR Y JUGAR": "ABANDON & PLAY",
		"Partida guardada.\nPuedes reanudarla desde Inicio.": "Run saved.\nYou can resume it from Home.",
	}
	for source in cases:
		var got := str(TranslationServer.translate(source))
		_expect(got == cases[source], "\"%s\" -> \"%s\" (dio \"%s\")" % [str(source).c_escape(), str(cases[source]).c_escape(), got.c_escape()])
	# Ninguna traducción puede perder o inventar marcadores %d / %s.
	var table: Dictionary = load("res://scripts/data/translations_en.gd").TABLE
	var marker := RegEx.create_from_string("%[-+0]*\\d*(?:\\.\\d+)?[sdf]")
	for source in table:
		var target := str(table[source])
		if target.contains("{0}"):
			continue
		_expect(marker.search_all(str(source)).size() >= marker.search_all(target).size(),
			"\"%s\" no usa más marcadores que su original" % target.c_escape())
		_expect(not target.strip_edges().is_empty(), "\"%s\" tiene traducción" % str(source).c_escape())
	TranslationServer.set_locale(previous)

func _test_language_setting() -> void:
	var localization: Node = root.get_node("Localization")
	var previous: String = localization.language
	localization.set_language("en")
	_expect(localization.locale() == "en" and _state.language == "en", "elegir inglés cambia el idioma y la preferencia")
	localization.set_language("es")
	_expect(localization.locale() == "es", "elegir español vuelve al original")
	localization.set_language("idioma_inexistente")
	_expect(localization.language == "es", "un idioma desconocido se ignora")
	localization.set_language(previous)
	_state.language = previous

# --- Reanudar partidas (RUN-RESUME) ----------------------------------------------

const STAGE_ONE := {"id": &"stage_01", "type": "stage", "index": 1, "name": "CRIPTAS DEL VACÍO", "chapter": 1, "level": 1, "gold_reward": 60, "gems_reward": 1}

## A world on stage 1, as MainLayout builds it (restoring when `snapshot` is set).
func _make_world(snapshot: Dictionary = {}) -> Node:
	var world: Node = load("res://scripts/game_world.gd").new()
	world.restore_snapshot = snapshot
	root.add_child(world)
	return world

func _drop_world(world: Node) -> void:
	if is_instance_valid(world):
		root.remove_child(world)
		world.free()

## Snapshot as it comes back from the save file (JSON round trip).
func _through_json(snapshot: Dictionary) -> Dictionary:
	var parsed = JSON.parse_string(JSON.stringify(snapshot))
	return parsed if parsed is Dictionary else {}

func _reset_run_state() -> void:
	_state.clear_run_snapshot_provider()
	_state.active_run = {}
	_state.current_stage_context = {}
	_state.screen = "menu"
	_state.set_boss_encounter(false)

## A world in the middle of a run: elapsed time, kills, a passive, an élite,
## orbs, a chest, a poison pool and pending loot.
func _busy_world() -> Node:
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.elapsed = 130.0
	world.kills = 7
	world.xp = 12
	world._kills_by_type = {"chaser": 7}
	world._events_fired.append(0)
	world.passives["might"] = 2
	world.spawn_elite(1)
	world.spawn_xp(Vector2(200, 0), 1)
	world.spawn_gold(Vector2(-200, 0), 6)
	world.spawn_pickup(Vector2(0, 220), EmberfallPickup.Kind.CHEST)
	world._spawn_poison_pool(Vector2(150, 150), 2)
	world._loot.append({"id": str(EquipmentCatalog.RECIPES[0]["id"]), "rarity": "rare"})
	return world

func _test_run_snapshot_contract() -> void:
	_reset_run_state()
	_expect(not _state.is_valid_run_snapshot({}), "una instantánea vacía no es válida")
	_expect(not _state.is_valid_run_snapshot("texto"), "un tipo incorrecto no es válido")
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var good: Dictionary = _through_json(world.capture_snapshot())
	_drop_world(world)
	_reset_run_state()
	_expect(_state.is_valid_run_snapshot(good), "la instantánea de una partida real es válida tras pasar por JSON")
	_expect(JSON.stringify(good).find("Object") == -1, "la instantánea no guarda nodos")
	var cases := {
		"versión desconocida": ["version", 99],
		"fase desconocida": ["phase", "jefe"],
		"escenario bloqueado": ["context", {"type": "stage", "index": 9}],
		"héroe que no se tiene": ["hero", {"id": "heroe_inexistente"}],
		"mundo dañado": ["world", "x"],
		"enemigos dañados": ["enemies", {"a": 1}],
	}
	for what in cases:
		var bad: Dictionary = good.duplicate(true)
		bad[cases[what][0]] = cases[what][1]
		_expect(not _state.is_valid_run_snapshot(bad), "se rechaza: %s" % what)
	var dead: Dictionary = good.duplicate(true)
	dead["player"]["hp"] = 0
	_expect(not _state.is_valid_run_snapshot(dead), "se rechaza un héroe sin vida")
	# Cargar un guardado con la partida dañada no bloquea ni pierde el perfil.
	var payload: Dictionary = _through_json(_state.save_payload())
	var gold_before: int = _state.gold
	for broken in ["texto", 5, {"version": 0}, null]:
		payload["active_run"] = broken
		_state.load_data(payload)
		_expect(not _state.has_resumable_run() and _state.gold == gold_before, "un active_run dañado (%s) se descarta y el perfil carga" % type_string(typeof(broken)))
	payload["active_run"] = good
	_state.load_data(_through_json(payload))
	_expect(_state.has_resumable_run(), "una partida guardada se conserva al cargar")
	var energy_before: int = _state.energy
	var gold_now: int = _state.gold
	_expect(_state.save_run_snapshot(good), "guardar una instantánea válida")
	_expect(_state.energy == energy_before and _state.gold == gold_now, "guardar la instantánea no toca energía ni oro")
	_expect(not _state.save_run_snapshot({"version": 1}), "no se guarda una instantánea inválida")
	_reset_run_state()

func _test_run_resume_world() -> void:
	_reset_run_state()
	var world := _busy_world()
	var enemies_before: int = world.enemies.size()
	var orbs_value := 0
	for orb in world.orbs:
		orbs_value += orb.value
	world.player.hp = world.player.max_hp - 1
	world.player.position = Vector2(64, -32)
	var gold_before: int = _state.gold
	_expect(world.suspend(), "guardar y salir conserva la partida")
	var saved: Dictionary = _through_json(_state.active_run)
	_drop_world(world)
	_expect(_state.gold == gold_before, "salir no cobra los orbes del suelo")
	_state.screen = "menu"
	var energy_before: int = _state.energy
	var stats_before: Dictionary = _state.run_stats.duplicate()
	_state.active_run = saved
	var snapshot: Dictionary = _state.prepare_resume()
	_expect(not snapshot.is_empty(), "prepare_resume entrega la partida")
	_expect(int(_state.current_stage_context.get("index", 0)) == 1, "reanudar restaura el escenario")
	var resumed := _make_world(snapshot)
	_expect(_state.energy == energy_before, "reanudar no cobra energía")
	_expect(_state.run_stats == stats_before, "reanudar no registra estadísticas de partida")
	_expect(_state.screen == "paused", "la partida reanudada empieza en pausa")
	_expect(is_equal_approx(resumed.elapsed, 130.0) and resumed.kills == 7 and resumed.xp == 12, "tiempo, bajas y experiencia se conservan")
	_expect(resumed.enemies.size() == enemies_before, "mismos enemigos (%d), sin los 4 iniciales extra" % enemies_before)
	_expect(resumed.enemies.filter(func(e): return e.elite_tier == 1).size() == 1, "el élite vuelve una sola vez")
	var restored_value := 0
	for orb in resumed.orbs:
		restored_value += orb.value
	_expect(restored_value == orbs_value, "los orbes del suelo vuelven con su valor")
	_expect(resumed.pickups.size() == 1 and resumed.pickups[0].kind == EmberfallPickup.Kind.CHEST, "el cofre sigue en el suelo")
	_expect(resumed.get_children().filter(func(c): return c.get_script() != null and str(c.get_script().resource_path).ends_with("poison_pool.gd")).size() == 1, "el charco venenoso vuelve")
	_expect(resumed.skills.size() == 1 and resumed.skill_level(resumed.own_weapon_id()) == 1, "el arma inicial no se concede de nuevo")
	_expect(resumed.passive_level("might") == 2, "las pasivas se conservan")
	_expect(resumed.player.hp == resumed.player.max_hp - 1 and resumed.player.position.is_equal_approx(Vector2(64, -32)), "vida y posición del héroe")
	_expect(Array(resumed._events_fired) == [0], "los eventos ya disparados no se repiten")
	_expect(resumed._loot.size() == 1, "el botín pendiente se conserva")
	_expect(resumed.gold_this_run() == 0, "el oro de la partida se cuenta una vez")
	_drop_world(resumed)
	_reset_run_state()

func _test_run_resume_level_up_and_boss() -> void:
	_reset_run_state()
	var world := _busy_world()
	world.spawn_boss()
	world.add_xp(world.XP_PER_LEVEL)
	var options: Array = Array(world.current_level_up_options)
	_expect(_state.screen == "level_up" and not options.is_empty(), "subir de nivel abre la elección")
	var rerolls: int = world.rerolls
	var snapshot: Dictionary = _through_json(world.capture_snapshot())
	_expect(str(snapshot.get("phase", "")) == "level_up", "la fase de subida de nivel se guarda")
	world.suspend()
	_drop_world(world)
	_state.screen = "menu"
	_state.active_run = snapshot
	var resumed := _make_world(_state.prepare_resume())
	_expect(_state.screen == "level_up", "se reabre la misma elección")
	_expect(Array(resumed.current_level_up_options) == options, "con las mismas cartas")
	_expect(resumed.rerolls == rerolls and resumed.pending_levels == 1, "sin gastar cambios ni niveles")
	_expect(resumed.boss_spawned and is_instance_valid(resumed.boss), "el jefe sigue en pie")
	_expect(resumed.enemies.filter(func(e): return e.is_boss).size() == 1, "hay un solo jefe")
	_expect(_state.boss_encounter_active, "la música de jefe vuelve")
	resumed.choose_power(options[0])
	_expect(_state.screen == "playing" and resumed.pending_levels == 0, "elegir una carta tras reanudar cierra la subida")
	_drop_world(resumed)
	_reset_run_state()

func _test_run_end_settles_once() -> void:
	_reset_run_state()
	var world := _busy_world()
	var kills_before := int(_state.run_stats.get("lifetime_kills", 0))
	var inventory_before: int = _state.equipment_inventory.size()
	var xp_before: int = _state.experience + _state.level * 100000
	_expect(_state.has_resumable_run(), "una partida nueva queda guardada desde el inicio")
	world.end_run(false)
	_expect(not _state.has_resumable_run(), "la derrota borra la partida guardada")
	_expect(_state.screen == "defeat", "y termina en derrota")
	_expect(int(_state.run_stats.get("lifetime_kills", 0)) == kills_before + 7, "las bajas se registran una vez")
	_expect(_state.equipment_inventory.size() == inventory_before + 1, "el botín se entrega una vez")
	_expect(_state._save_batch_depth == 0, "el guardado por lotes queda cerrado")
	_expect(world.capture_snapshot().is_empty(), "una partida terminada no genera instantánea")
	var xp_after: int = _state.experience + _state.level * 100000
	_expect(xp_after > xp_before, "la derrota da experiencia")
	_state.screen = "playing"
	world.end_run(false)
	_expect(int(_state.run_stats.get("lifetime_kills", 0)) == kills_before + 7, "repetir end_run no suma bajas otra vez")
	_expect(_state.equipment_inventory.size() == inventory_before + 1, "ni botín")
	_expect(not _state.has_resumable_run(), "ni revive la partida guardada")
	_drop_world(world)
	_reset_run_state()

func _test_run_forfeit() -> void:
	_reset_run_state()
	var world := _busy_world()
	world.suspend()
	var snapshot: Dictionary = _through_json(_state.active_run)
	_drop_world(world)
	_reset_run_state()
	_state.active_run = snapshot
	var kills_before := int(_state.run_stats.get("lifetime_kills", 0))
	var inventory_before: int = _state.equipment_inventory.size()
	var energy_before: int = _state.energy
	var rewards: Dictionary = _state.forfeit_pending_run()
	_expect(not _state.has_resumable_run(), "abandonar desde el menú borra la partida")
	_expect(int(rewards.get("xp", 0)) > 0, "abandonar entrega la experiencia de derrota")
	_expect(int(_state.run_stats.get("lifetime_kills", 0)) == kills_before + 7, "abandonar registra las bajas una vez")
	_expect(_state.equipment_inventory.size() == inventory_before + 1, "abandonar entrega el botín pendiente")
	_expect(_state.forfeit_pending_run().is_empty(), "abandonar dos veces no entrega nada")
	_expect(int(_state.run_stats.get("lifetime_kills", 0)) == kills_before + 7 and _state.energy == energy_before, "ni cambia bajas ni energía")
	_reset_run_state()

# --- Campaña: 5 capítulos x 3 subcapítulos --------------------------------------

func _test_campaign_chapters() -> void:
	_expect(_state.STAGE_COUNT == 15, "la campaña tiene 15 etapas")
	_expect(ChapterCatalog.STAGE_NAMES.size() == _state.STAGE_COUNT, "cada etapa tiene nombre")
	var expected_chapters := [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5]
	var chapters_ok := true
	var subs_ok := true
	for i in 15:
		chapters_ok = chapters_ok and ChapterCatalog.chapter_of_stage(i + 1) == expected_chapters[i]
		subs_ok = subs_ok and ChapterCatalog.subchapter_of_stage(i + 1) == i % 3 + 1
	_expect(chapters_ok, "las etapas se agrupan de a 3 por capítulo")
	_expect(subs_ok, "cada capítulo numera sus subcapítulos 1-3")
	_expect(is_equal_approx(ChapterCatalog.stage_difficulty(1), 1.0), "la etapa 1-1 no cambia de dificultad")
	_expect(is_equal_approx(ChapterCatalog.stage_difficulty(4), 1.15), "cada capítulo suma 15%")
	_expect(is_equal_approx(ChapterCatalog.stage_difficulty(15), 1.7), "la 5-3 es x1.7")
	var rising := true
	for i in range(1, 15):
		rising = rising and ChapterCatalog.stage_difficulty(i + 1) > ChapterCatalog.stage_difficulty(i)
	_expect(rising, "la dificultad sube en cada etapa")
	_expect(ChapterCatalog.chapter_of_stage(99) == 5 and ChapterCatalog.chapter_of_stage(0) == 1, "índices fuera de rango no rompen")

## Enemy scripts use autoloads, so they are loaded here (at run time) instead
## of being named in this file, which compiles before autoloads exist.
func _test_chapter_art() -> void:
	var enemy_script: GDScript = load("res://scripts/components/enemy.gd")
	var boss_script: GDScript = load("res://scripts/components/boss_enemy.gd")
	var variants: Dictionary = boss_script.get_script_constant_map()["Variant"]
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		_expect(ResourceLoader.exists(ChapterCatalog.floor_path(chapter)), "el capítulo %d tiene suelo" % chapter)
		var decor := "res://assets/mundo/decorados/cap%d/" % ChapterCatalog.decor_folder(chapter)
		_expect(DirAccess.dir_exists_absolute(decor), "el capítulo %d tiene decorados" % chapter)
		var variant := int(variants.get(ChapterCatalog.boss_variant_name(chapter), -1))
		_expect(variant >= 0, "el jefe del capítulo %d existe" % chapter)
		_expect(ResourceLoader.exists(str(boss_script.art_folder(variant)) + "idle.png"), "el jefe del capítulo %d tiene arte" % chapter)
		for folder in ["chaser", "fast", "tank", "shooter", "charger", "elite"]:
			var art: Dictionary = enemy_script.walk_art(folder, chapter)
			_expect((art["side"] as Array).size() == 3, "cap %d %s tiene 3 cuadros" % [chapter, folder])
			if ChapterCatalog.roster_folder(chapter, folder) != "":
				_expect((art["front"] as Array).size() == 3, "cap %d %s tiene vista de frente" % [chapter, folder])
				_expect(bool(art["pixel"]) and int(art["facing"]) == 1, "cap %d %s es pixel art mirando a la derecha" % [chapter, folder])
	# Every roster creature has a bestiary entry with its own picture.
	var bestiary: GDScript = load("res://scripts/data/bestiary_catalog.gd")
	var entries: Array = bestiary.get_script_constant_map()["ENTRIES"]
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		for folder in ["chaser", "fast", "tank", "shooter", "charger", "elite"]:
			var path := ChapterCatalog.roster_folder(chapter, folder)
			if path == "":
				continue
			var listed := entries.filter(func(e): return e.has("roster") and ChapterCatalog.ENEMY_DIR + str(e["roster"]) == path)
			_expect(listed.size() == 1, "el bestiario lista %s" % path)
			if listed.size() == 1:
				_expect(bestiary.texture(listed[0]) != null, "%s tiene imagen en el bestiario" % path)
	for which in [3, 4]:
		_expect(bestiary.has("boss_%d" % which), "el bestiario lista al jefe %d" % which)
	_expect(not bool(enemy_script.walk_art("chaser", 1)["pixel"]), "el arte clásico se sigue suavizando")

func _test_campaign_save_progress() -> void:
	_state.load_data({"highest_stage_cleared": 10})
	_expect(_state.highest_stage_cleared == 10, "un guardado viejo conserva su progreso por índice")
	_expect(_state.is_stage_unlocked(11) and not _state.is_stage_unlocked(12), "desbloquea la siguiente etapa")
	_state.load_data({"highest_stage_cleared": 99})
	_expect(_state.highest_stage_cleared == 15, "el progreso se recorta a 15 etapas")
	_state.load_data({"highest_stage_cleared": 15, "level": 14})
	_expect(not _state.are_dungeons_unlocked() and not _state.is_dungeon_unlocked(1), "con toda la campaña pero nivel 14, las mazmorras siguen cerradas")
	_expect(not _state.begin_stage({"type": "dungeon", "index": 1, "chapter": 1}), "y no se puede entrar a una")
	_state.load_data({"highest_stage_cleared": 0, "level": 15})
	_expect(_state.are_dungeons_unlocked() and _state.is_dungeon_unlocked(1) and not _state.is_dungeon_unlocked(2), "al nivel 15 se abren, sin importar la campaña; la 2 pide superar la 1")
	# Subir del 14 al 15 las abre y deja un aviso, una sola vez.
	_state.load_data({"level": 14, "experience": 0, "experience_to_next": 100})
	var before: int = _state.notifications.size()
	_state.add_experience(99)
	_expect(not _state.are_dungeons_unlocked() and _state.notifications.size() == before, "a un punto del 15 siguen cerradas")
	_state.add_experience(1)
	_expect(_state.level == 15 and _state.are_dungeons_unlocked(), "al llegar al 15 se abren")
	_expect(_state.notifications.size() == before + 1 and str(_state.notifications[0].get("text", "")) == "¡Mazmorras desbloqueadas!", "y avisa")
	_state.add_experience(500)
	_expect(_state.notifications.size() == before + 1, "el aviso no se repite al seguir subiendo")
	_state.load_data({})

## Frasco Tóxico: the splash, pool and stacking poison; Peste Negra's pools
## stay plain; Plaga Abisal's contagion respects its cap.
func _test_frasco_toxico() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var far := Vector2(900, 900)
	var make_target := func() -> Node:
		var enemy: Node = world._spawn_enemy_at(far, 0)
		enemy.max_hp = 100000
		enemy.hp = 100000
		enemy.move_speed = 0.0
		return enemy
	# Stacking poison: re-poisoned between ticks it doubles, up to the cap.
	var stacked: Node = make_target.call()
	stacked.apply_poison(3.0, 5, 2)
	stacked._tick_status(1.0)
	_expect(stacked.hp == 100000 - 5, "el primer tick de veneno hace su daño base")
	stacked.apply_poison(3.0, 5, 2)
	stacked._tick_status(1.0)
	_expect(stacked.hp == 100000 - 15, "renovado, el veneno se acumula ×2")
	stacked.apply_poison(3.0, 5, 2)
	stacked._tick_status(1.0)
	_expect(stacked.hp == 100000 - 25, "no pasa del tope de acumulación")
	var plain: Node = make_target.call()
	plain.apply_poison(3.0, 5)
	plain._tick_status(1.0)
	plain.apply_poison(3.0, 5)
	plain._tick_status(1.0)
	_expect(plain.hp == 100000 - 10, "el veneno común no se acumula")
	# Old saves have no stack fields.
	var old_save: Dictionary = plain.to_snapshot()
	old_save["poison"] = [2.0, 0.5, 4]
	plain.apply_snapshot(old_save)
	_expect(plain.poison_stacks == 1 and plain.poison_stack_cap == 1, "un guardado sin acumulación carga con 1")
	var round_trip: Dictionary = stacked.to_snapshot()
	plain.apply_snapshot(_through_json({"e": round_trip})["e"])
	_expect(plain.poison_stacks == 2 and plain.poison_stack_cap == 2, "la acumulación se guarda y se restaura")
	# The splash and the pool.
	world.skills["poison_bomb"] = 5
	var splashed: Node = make_target.call()
	world._land_poison_bomb(far, 5)
	_expect(splashed.hp < 100000, "el frasco salpica al caer")
	var pools: Array = world.get_children().filter(_is_pool)
	_expect(pools.size() == 1 and pools[0].direct_damage > 0 and pools[0].stack_cap == 2, "el charco del frasco daña y acumula a nivel 5")
	world._spawn_poison_pool(far + Vector2(300, 0), 3)
	var weapon_pool: Node = world.get_children().filter(_is_pool).back()
	_expect(weapon_pool.direct_damage == 0 and weapon_pool.stack_cap == 1, "los charcos de Peste Negra no cambian")
	# Contagion only once evolved, capped.
	world._spread_contagion(far)
	_expect(world._contagion_pools == 0, "sin evolución no hay contagio")
	world.evolved.append("poison_bomb")
	for i in 10:
		world._spread_contagion(far + Vector2(0, 20 * i))
	_expect(world._contagion_pools == world.CONTAGION_POOL_CAP, "el contagio respeta el tope de charcos")
	_drop_world(world)
	_reset_run_state()

func _is_pool(node: Node) -> bool:
	return node.get_script() != null and str(node.get_script().resource_path).ends_with("poison_pool.gd")

## Eclipse Eterno: a second layer with as many moons, on a wider orbit,
## turning the other way.
func _test_eclipse_eterno() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.skills["orbital"] = 5
	world._refresh_powers()
	var wave: Node = world._orbital_wave
	_expect(wave._moons.size() == 5, "nivel 5: una capa de 5 lunas")
	world.passives["amount"] = 4
	world._refresh_powers()
	_expect(wave._moons.size() == 9, "sin límite: nivel 5 con +4 da 9 lunas")
	world.skills["orbital"] = 1
	world._refresh_powers()
	_expect(wave._moons.size() == 5, "nivel 1 con +4 da 5 lunas")
	world.passives.erase("amount")
	world._refresh_powers()
	_expect(wave._moons.size() == 1, "nivel 1: una sola luna")
	world.skills["orbital"] = 5
	world.evolved.append("orbital")
	world._refresh_powers()
	_expect(wave._moons.size() == 10, "evolucionada: dos capas de 5 lunas")
	var inner_before: Vector2 = wave.moon_offset(0)
	var outer_before: Vector2 = wave.moon_offset(5)
	_expect(outer_before.length() > inner_before.length() * 1.3, "la segunda capa gira más lejos")
	wave._orbit_time += 0.1
	var inner_turn := inner_before.angle_to(wave.moon_offset(0))
	var outer_turn := outer_before.angle_to(wave.moon_offset(5))
	_expect(signf(inner_turn) == -signf(outer_turn) and inner_turn != 0.0, "las capas giran en sentidos opuestos")
	world._refresh_powers()
	_expect(wave._moons.size() == 10, "elegir otra mejora no rehace las lunas de más")
	_drop_world(world)
	_reset_run_state()

## Evolution partners, Corona Solar's healing, the reworked levels and the
## glacier snow.
func _test_evolution_pairs() -> void:
	var catalog: GDScript = load("res://scripts/data/ability_catalog.gd")
	_expect(catalog.evolution_partner("orbital") == "might", "Eclipse Eterno evoluciona con Fuerza")
	_expect(catalog.evolution_partner("blizzard") == "duration", "Invierno Perpetuo evoluciona con Duración")
	_expect(catalog.evolution_partner("boomerang") == "armor", "Torbellino de Acero evoluciona con Armadura")
	var used := {}
	for id in catalog.ACTIVES:
		var partner: String = catalog.evolution_partner(id)
		# Hay 12 activas y 11 pasivas: solo Dagas y Meteoros comparten la suya.
		_expect(not used.has(partner) or (partner == "cooldown" and id == "meteor"), "%s no comparte pasiva de evolución (%s)" % [id, partner])
		used[partner] = true
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.skills["fire"] = 5
	world.evolved.append("fire")
	world._refresh_powers()
	world.player.hp = 1
	var near: Node = world._spawn_enemy_at(world.player.global_position + Vector2(30, 0), 0)
	for i in world.CORONA_KILLS_PER_HEAL - 1:
		world._note_corona_kill(near)
	_expect(world.player.hp == 1, "Corona Solar no cura antes de tiempo")
	world._note_corona_kill(near)
	_expect(world.player.hp == 2, "Corona Solar cura medio corazón cada %d muertes" % world.CORONA_KILLS_PER_HEAL)
	var far: Node = world._spawn_enemy_at(world.player.global_position + Vector2(900, 0), 0)
	for i in world.CORONA_KILLS_PER_HEAL:
		world._note_corona_kill(far)
	_expect(world.player.hp == 2, "las muertes fuera de la corona no curan")
	_expect(world.boomerang_interval(4) < world.boomerang_interval(3) and world.boomerang_size(2) > world.boomerang_size(1), "los niveles 2 y 4 de la hacha suman algo")
	_expect(world.meteor_interval(4) < world.meteor_interval(3) and world.meteor_radius(2) > world.meteor_radius(1) * 1.1, "los niveles 2 y 4 de los meteoros suman algo")
	_drop_world(world)
	_reset_run_state()
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		_expect((ChapterCatalog.weather(chapter) == "snow") == (chapter >= 4), "nieve solo en el glaciar (capítulo %d)" % chapter)

## Tajo Sombrío: the cross from level 3 and Guadaña's burst on every kill.
func _test_tajo_sombrio() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	for enemy in world.enemies.duplicate():
		enemy.queue_free()
	world.enemies.clear()
	var origin: Vector2 = world.player.global_position
	var make := func(offset: Vector2, hp: int) -> Node:
		var enemy: Node = world._spawn_enemy_at(origin + offset, 0)
		enemy.max_hp = hp
		enemy.hp = hp
		return enemy
	var side: Node = make.call(Vector2(90, 0), 100000)
	var above: Node = make.call(Vector2(0, -90), 100000)
	world._trigger_slash(2)
	_expect(side.hp < 100000 and above.hp == 100000, "nivel 2: solo el corte horizontal")
	world._trigger_slash(3)
	_expect(above.hp < 100000, "nivel 3: el corte vertical forma una cruz")
	world.evolved.append("slash")
	var victim: Node = make.call(Vector2(-90, 50), 1)
	# Outside the cut (across > 60) but within the burst (50 px from the victim).
	var bystander: Node = make.call(Vector2(-90, 100), 100000)
	world._trigger_slash(1)
	_expect(not is_instance_valid(victim) or victim.dead, "el tajo mata al enemigo débil")
	_expect(bystander.hp < 100000, "Guadaña del Vacío: la baja estalla aunque no sea crítica")
	_drop_world(world)
	_reset_run_state()

## Cadena Eléctrica: the rain drops exactly storm_bolts() over 3 s, only on
## enemies in view, hurting and shocking a small circle.
func _test_cadena_electrica() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	for enemy in world.enemies.duplicate():
		enemy.queue_free()
	world.enemies.clear()
	var origin: Vector2 = world.player.global_position
	world.skills["chain"] = 1
	_expect(world.storm_bolts(1) == 3, "nivel 1: 3 rayos")
	world.passives["amount"] = 1
	_expect(world.storm_bolts(1) == 4, "nivel 1 con Amplitud: 4 rayos")
	world._start_storm(1, world.STORM_INTERVAL)
	_expect(world._storm_queue.size() == 4, "los 4 rayos quedan en espera")
	_expect(world._storm_queue.max() <= world.STORM_INTERVAL and world._storm_queue.max() > world.STORM_INTERVAL * 0.7, "caen repartidos en los 3 s")
	world._tick_storm(world.STORM_INTERVAL * 0.5)
	_expect(world._storm_queue.size() == 2, "a mitad de tiempo cayeron 2 (sin enemigos tampoco falla)")
	world._tick_storm(world.STORM_INTERVAL)
	_expect(world._storm_queue.is_empty(), "a los 3 s cayeron todos")
	var make := func(offset: Vector2) -> Node:
		var enemy: Node = world._spawn_enemy_at(origin + offset, 0)
		enemy.max_hp = 100000
		enemy.hp = 100000
		return enemy
	var target: Node = make.call(Vector2(60, 0))
	var far: Node = make.call(Vector2(5000, 0))
	for i in 10:
		world._strike_bolt(1)
	_expect(target.hp < 100000 and target.shock_timer > 0.0, "el rayo daña y electrocuta")
	_expect(far.hp == 100000, "no caen rayos fuera de la pantalla")
	var near: Node = make.call(Vector2(60, 20))
	world._strike_bolt(1)
	_expect(near.hp < 100000, "alcanza a los que están al lado")
	world.evolved.append("chain")
	_expect(world.storm_bolts(1) == 8, "Tormenta Viva: el doble de rayos")
	_drop_world(world)
	_reset_run_state()

## Imán pulls only XP gems, Imán dorado only coins; the new kind survives a save.
func _test_iman_dorado() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var make_orb := func(gold: bool) -> Node:
		var orb: Node = load("res://scripts/components/xp_orb.gd").new()
		orb.setup(5, gold)
		orb.position = world.player.position + Vector2(900, 0)
		world.add_child(orb)
		world.orbs.append(orb)
		return orb
	var gem: Node = make_orb.call(false)
	var coin: Node = make_orb.call(true)
	var kinds: Dictionary = load("res://scripts/components/pickup.gd").get_script_constant_map()["Kind"]
	world.spawn_pickup(world.player.position + Vector2(500, 0), kinds["GOLD_MAGNET"])
	var saved: Dictionary = _through_json(world.pickups.back().to_snapshot())
	_expect(int(saved["kind"]) == 5, "el imán dorado se guarda con la partida")
	world._collect_pickup(world.pickups.back())
	_expect(coin.magnetized and not gem.magnetized, "el imán dorado atrae solo las monedas")
	coin.magnetized = false
	world.spawn_pickup(world.player.position + Vector2(500, 0), kinds["MAGNET"])
	world._collect_pickup(world.pickups.back())
	_expect(gem.magnetized and not coin.magnetized, "el imán común atrae solo la experiencia")
	_drop_world(world)
	_reset_run_state()

## A small drop nobody picked up leaves the world's list when it fades.
func _test_objeto_vencido() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var kinds: Dictionary = load("res://scripts/components/pickup.gd").get_script_constant_map()["Kind"]
	world.spawn_pickup(world.player.position + Vector2(900, 0), kinds["POTION"])
	world.spawn_pickup(world.player.position + Vector2(900, 0), kinds["CHEST"])
	var potion: Node = world.pickups[0]
	potion._age = potion.SMALL_DROP_LIFETIME
	_expect(not potion.tick(world.player, 0.1) and potion.is_queued_for_deletion(), "la poción vence sin recogerse")
	potion.free() # lo mismo que hace queue_free() al final del cuadro
	_expect(world.pickups.size() == 1 and is_instance_valid(world.pickups[0]), "el objeto vencido sale de la lista y el cofre queda")
	_drop_world(world)
	_reset_run_state()

## El autoguardado escribe en otro hilo: tiene que dejar lo mismo que save(),
## y un guardado posterior no puede quedar pisado por uno más viejo. Usa sus
## propios archivos: nunca toca la partida del jugador.
func _test_autoguardado() -> void:
	_reset_run_state()
	var paths := ["user://prueba_guardado.json", "user://prueba_guardado.bak.json", "user://prueba_guardado.tmp.json"]
	var gold: int = _state.gold
	_state._save_path = paths[0]
	_state._backup_path = paths[1]
	_state._temp_path = paths[2]
	_state.persistence_enabled = true
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.spawn_xp(Vector2(300, 0))
	_state.gold = 111
	_state.save_in_background()
	_state.gold = 222 # posterior a la copia: no entra en ese guardado
	_state._wait_for_background_save()
	var stored: Dictionary = _state._read_save()
	_expect(int(stored.get("gold", -1)) == 111, "el autoguardado escribe el estado del momento en que se pidió")
	_expect(_state.is_valid_run_snapshot(stored.get("active_run")), "el autoguardado incluye la partida en curso")
	for i in 5:
		_state.gold = 1000 + i
		_state.save_in_background()
	_state.gold = 333
	_state.save()
	_expect(_state._background_save == -1 and int(_state._read_save().get("gold", -1)) == 333, "un guardado normal espera al automático y queda último")
	_expect(not FileAccess.file_exists(paths[2]) and FileAccess.file_exists(paths[1]), "no quedan temporales y hay copia de respaldo")
	_drop_world(world)
	_state.persistence_enabled = false
	_state._save_path = _state.SAVE_PATH
	_state._backup_path = _state.BACKUP_PATH
	_state._temp_path = _state.TEMP_PATH
	_state.gold = gold
	for path in paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_reset_run_state()

## One per process: the parts of --part run at the same time.
var TEST_SAVE: Array[String] = ["user://prueba_guardado_%d.json" % OS.get_process_id(), "user://prueba_guardado_%d.bak.json" % OS.get_process_id(), "user://prueba_guardado_%d.tmp.json" % OS.get_process_id()]

## Escritura real, pero en archivos propios: nunca toca la partida del jugador.
func _use_test_save() -> void:
	_state._wait_for_background_save()
	_remove_test_save()
	_state._save_path = TEST_SAVE[0]
	_state._backup_path = TEST_SAVE[1]
	_state._temp_path = TEST_SAVE[2]
	_state.persistence_enabled = true

func _restore_real_save() -> void:
	_state._wait_for_background_save()
	_state.persistence_enabled = false
	_state._save_path = _state.SAVE_PATH
	_state._backup_path = _state.BACKUP_PATH
	_state._temp_path = _state.TEMP_PATH
	_state._save_dirty = false
	_state._background_save_queued = false
	_remove_test_save()

func _remove_test_save() -> void:
	for path in TEST_SAVE:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

## Una carpeta que no existe: escribir ahí falla, como un disco lleno.
const BAD_TEMP := "user://carpeta_inexistente/x.json"

func _test_guardado_fallido() -> void:
	_reset_run_state()
	var gold: int = _state.gold
	_use_test_save()
	_state.gold = 10
	_expect(_state.save(), "save() avisa que guardó")
	_state._temp_path = BAD_TEMP
	_state.gold = 20
	_expect(not _state.save() and _state._save_dirty, "save() avisa que falló y queda pendiente")
	_expect(int(_state._read_save().get("gold", -1)) == 10, "el guardado anterior sigue intacto")
	_state.save_in_background()
	_state._wait_for_background_save()
	_expect(_state._save_dirty, "un guardado en segundo plano que falla también queda pendiente")
	_state._temp_path = TEST_SAVE[2]
	_state._last_dirty_save_at = 0.0
	_state._on_energy_tick()
	_state._wait_for_background_save()
	_expect(not _state._save_dirty and int(_state._read_save().get("gold", -1)) == 20, "se reintenta solo")
	_restore_real_save()
	_state.gold = gold

## Un guardado editado a mano cuenta como dañado: se usa el respaldo.
func _test_guardado_firmado() -> void:
	_reset_run_state()
	var gems: int = _state.gems
	_use_test_save()
	_state._require_signature = true
	_state.gems = 10
	_state.save()
	_state.gems = 20
	_state.save()
	var good := FileAccess.get_file_as_string(TEST_SAVE[0])
	_expect(int(_state._read_save().get("gems", -1)) == 20 and not _state._read_save().has("sig"), "un guardado propio se lee")
	_expect(good.contains('"gems":20'), "las gemas están en el archivo")
	_write_text(TEST_SAVE[0], good.replace('"gems":20', '"gems":99999'))
	_expect(int(_state._read_save().get("gems", -1)) == 10, "con las gemas cambiadas se usa el respaldo")
	_state.gems = 30
	_expect(_state.save() and int(_state._read_save_file(TEST_SAVE[1]).get("gems", -1)) == 10, "y el editado no reemplaza al respaldo")
	_expect(int(_state._read_save().get("gems", -1)) == 30, "después se guarda normal")
	var parsed: Dictionary = JSON.parse_string(good)
	parsed.erase("sig")
	for text in [JSON.stringify(parsed), '{"sig":"%s",%s' % ["0".repeat(64), good.substr(75)], '{"sig":"', '{"sig":"x"}']:
		_write_text(TEST_SAVE[0], text)
		_expect(_state._read_save_file(TEST_SAVE[0]).is_empty(), "sin firma o con otra no se acepta")
	_state._require_signature = false
	_write_text(TEST_SAVE[0], JSON.stringify(parsed))
	_expect(int(_state._read_save().get("gems", -1)) == 20, "en depuración sí, para probar y no perder los anteriores")
	_state._require_signature = not OS.is_debug_build()
	_restore_real_save()
	_state.gems = gems

func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

## Guardar ya no relee el archivo cada vez: aun así conserva los datos que no
## conoce, nota si el archivo cambió por fuera y no respalda uno dañado.
func _test_guardado_sin_perder_datos() -> void:
	_reset_run_state()
	var gold: int = _state.gold
	_use_test_save()
	_write_text(TEST_SAVE[0], JSON.stringify({"gold": 1, "dato_futuro": "a"}))
	_state.gold = 2
	_state.save()
	_expect(str(_state._read_save_file(TEST_SAVE[1]).get("dato_futuro")) == "a", "el guardado anterior pasa a ser el respaldo")
	_state.gold = 3
	_state.save()
	var stored: Dictionary = _state._read_save_file(TEST_SAVE[0])
	_expect(int(stored.get("gold", -1)) == 3 and str(stored.get("dato_futuro")) == "a", "conserva los datos que no conoce")
	_expect(int(_state._read_save_file(TEST_SAVE[1]).get("gold", -1)) == 2, "el respaldo es el guardado anterior")
	stored["dato_futuro"] = "b"
	_write_text(TEST_SAVE[0], JSON.stringify(stored))
	_state.save()
	_expect(str(_state._read_save_file(TEST_SAVE[0]).get("dato_futuro")) == "b", "nota que el archivo cambió por fuera")
	_write_text(TEST_SAVE[0], "{dañado")
	_state.gold = 4
	_expect(_state.save(), "guarda aunque el principal esté dañado")
	_expect(int(_state._read_save_file(TEST_SAVE[0]).get("gold", -1)) == 4, "y lo reemplaza por uno sano")
	_expect(int(_state._read_save_file(TEST_SAVE[1]).get("gold", -1)) == 3, "el dañado no pisa el respaldo")
	# La app se cierra entre los dos cambios de nombre: queda solo el respaldo.
	DirAccess.remove_absolute(TEST_SAVE[0])
	_expect(int(_state._read_save().get("gold", -1)) == 3, "sin principal se carga el respaldo")
	_restore_real_save()
	_state.gold = gold

## Oro, subida de nivel, pausa y jefe guardan en otro hilo, y ninguno espera
## al que todavía está escribiendo.
func _test_guardado_en_combate() -> void:
	_reset_run_state()
	var gold: int = _state.gold
	_use_test_save()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	_state.screen = "playing"
	_state.gold = 500
	_state.add_gold(1)
	_state._last_dirty_save_at = 0.0
	_state._on_energy_tick()
	_expect(_state._background_save != -1, "el oro recogido se guarda en segundo plano")
	_state._wait_for_background_save()
	_expect(int(_state._read_save().get("gold", -1)) == 501, "y llega al disco")
	_state.change_screen("paused")
	_expect(_state._background_save != -1, "la pausa guarda en segundo plano")
	_state._wait_for_background_save()
	_expect(_state.is_valid_run_snapshot(_state._read_save().get("active_run")), "con la partida incluida")
	_state.change_screen("playing")
	world._create_boss(Vector2(200, 0))
	_expect(_state._background_save != -1, "el jefe aparece sin frenar el juego")
	_state._wait_for_background_save()
	# Uno todavía escribiendo (tarea lenta a propósito) y otro pedido.
	_state._background_save = WorkerThreadPool.add_task(func(): OS.delay_msec(400))
	_state.gold = 777
	var start := Time.get_ticks_msec()
	_state.save_in_background()
	_expect(Time.get_ticks_msec() - start < 200 and _state._background_save_queued, "pedir otro no espera al anterior")
	_state._wait_for_background_save()
	_state._last_dirty_save_at = Time.get_unix_time_from_system()
	_state._on_energy_tick()
	_state._wait_for_background_save()
	_expect(int(_state._read_save().get("gold", -1)) == 777 and not _state._background_save_queued, "el pedido en espera se escribe en el segundo siguiente")
	_drop_world(world)
	_restore_real_save()
	_state.gold = gold
	_reset_run_state()

## Tienda de mentira con lo que Monetization usa del plugin.
class FakeBilling extends RefCounted:
	var ready := true
	var consumed: Array[String] = []
	var queries := 0
	var connections := 0
	var purchase_code := 0
	func is_ready() -> bool: return ready
	func start_connection() -> void: connections += 1
	func query_purchases(_type) -> void: queries += 1
	func purchase(_id: String) -> Dictionary: return {"response_code": purchase_code}
	func consume_purchase(token: String) -> void: consumed.append(token)

func _paid(offer_id: String, token: String) -> Dictionary:
	return {"response_code": 0, "purchases": [{"purchase_state": 1, "purchase_token": token, "product_ids": [offer_id]}]}

func _fake_store() -> FakeBilling:
	var store := root.get_node("Monetization")
	var fake := FakeBilling.new()
	store._billing = fake
	store.billing_backend = store.Backend.PLAY
	store._recheck_scheduled = true # sin temporizadores reales
	return fake

func _drop_fake_store() -> void:
	var store := root.get_node("Monetization")
	store._billing = null
	store.billing_backend = store.Backend.SIMULATED
	store._recheck_scheduled = false
	store._consuming.clear()
	store._buying = ""

## Lo pagado no se consume en la tienda hasta que la entrega está en el disco.
func _test_compra_solo_con_guardado() -> void:
	_reset_run_state()
	var store := root.get_node("Monetization")
	var gems: int = _state.gems
	var offer: Dictionary = _state.GEM_OFFERS[0]
	var id := str(offer.id)
	var results: Array = []
	var listen := func(_id: String, ok: bool, _message: String): results.append(ok)
	store.purchase_finished.connect(listen)
	_use_test_save()
	var fake := _fake_store()
	_state._temp_path = BAD_TEMP
	store.buy(id)
	store._on_purchases(_paid(id, "tok-falla"))
	_expect(fake.consumed.is_empty(), "si no se pudo guardar, no se consume")
	_expect(results == [false] and not store.is_busy(), "avisa y la tienda no queda bloqueada")
	_expect(_state.gems == gems + int(offer.amount), "las gemas ya están en la partida")
	store._on_purchases_queried(_paid(id, "tok-falla"))
	_expect(fake.consumed.is_empty(), "mientras siga fallando, no se consume")
	_state._temp_path = TEST_SAVE[2]
	store._on_purchases_queried(_paid(id, "tok-falla"))
	_expect(fake.consumed == ["tok-falla"], "cuando se puede guardar, se consume")
	_expect(_state.gems == gems + int(offer.amount), "sin entregarla dos veces")
	_expect("tok-falla" in _state._read_save().get("processed_purchases", []), "y queda registrada en el disco")
	store._on_purchases(_paid("producto_inexistente", "tok-raro"))
	_expect(fake.consumed == ["tok-falla"], "un producto desconocido no se consume")
	_restore_real_save()
	_drop_fake_store()
	store.purchase_finished.disconnect(listen)
	_state.processed_purchases.erase("tok-falla")
	_state.gems = gems

func _test_compras_trabadas() -> void:
	_reset_run_state()
	var store := root.get_node("Monetization")
	var gems: int = _state.gems
	var id := str(_state.GEM_OFFERS[0].id)
	var results: Array = []
	var listen := func(_id: String, ok: bool, _message: String): results.append(ok)
	store.purchase_finished.connect(listen)
	var fake := _fake_store()
	store.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_expect(fake.queries == 1, "al volver a la app se revisan las compras")
	fake.ready = false
	store.recheck_purchases()
	_expect(fake.connections == 1 and fake.queries == 1, "sin conexión, primero reconecta")
	fake.ready = true
	fake.purchase_code = 7
	store.buy(id)
	_expect(fake.queries == 2 and results == [false] and not store.is_busy(), "«ya lo tienes» al abrir la compra la busca para entregarla")
	fake.purchase_code = 0
	store.buy(id)
	store._on_purchases({"response_code": 7})
	_expect(fake.queries == 3 and not store.is_busy(), "«ya lo tienes» al terminar también")
	store.buy(id)
	store._on_purchases_queried({"response_code": 12})
	_expect(store.is_busy(), "una consulta fallida no corta la compra abierta")
	store._on_purchases(_paid(id, "tok-1"))
	store._on_purchases_queried(_paid(id, "tok-1"))
	_expect(fake.consumed == ["tok-1"], "la misma compra no se consume dos veces a la vez")
	store._on_consumed({"response_code": 12, "token": "tok-1"})
	_expect(results.back() == true and not store.is_busy(), "si falla el consumo, la compra ya entregada cuenta como hecha")
	store._on_purchases_queried(_paid(id, "tok-1"))
	_expect(fake.consumed == ["tok-1", "tok-1"], "y el consumo se reintenta")
	store._on_billing_disconnected()
	store._on_purchases_queried(_paid(id, "tok-1"))
	_expect(fake.consumed.size() == 3, "también si se cortó la conexión en el medio")
	_expect(_state.gems == gems + int(_state.GEM_OFFERS[0].amount), "todo eso entrega una sola vez")
	_drop_fake_store()
	store.purchase_finished.disconnect(listen)
	_state.processed_purchases.erase("tok-1")
	_state.gems = gems

## La pantalla de carga pide todo lo que los enemigos y el jefe van a dibujar.
func _test_precarga_del_capitulo() -> void:
	_reset_run_state()
	var enemy_script: Script = load("res://scripts/components/enemy.gd")
	var boss_script: Script = load("res://scripts/components/boss_enemy.gd")
	for chapter in [1, 2, 3, 4, 5, 101, 102]:
		var paths: Array = enemy_script.chapter_art_paths(chapter)
		var missing: Array[String] = []
		for folder in enemy_script.ART_FOLDERS:
			var art: Dictionary = enemy_script.walk_art(folder, chapter)
			for frame: Texture2D in art["side"] + art["front"] + art["back"]:
				if frame.resource_path not in paths:
					missing.append(frame.resource_path)
		_expect(missing.is_empty(), "capítulo %d: enemigos precargados (faltan %s)" % [chapter, missing])
		_state.current_stage_context = {"chapter": chapter}
		var world: Node = load("res://scripts/game_world.gd").new()
		var boss: Node = boss_script.new()
		boss.configure_variant(world._boss_variant_for_chapter())
		world._dress_boss(boss)
		var boss_paths: Array = boss_script.chapter_art_paths(chapter)
		missing.clear()
		for frame: Texture2D in boss._poses + boss._walk["side"] + boss._walk["front"] + boss._walk["back"]:
			if frame.resource_path not in boss_paths:
				missing.append(frame.resource_path)
		_expect(missing.is_empty(), "capítulo %d: jefe precargado (faltan %s)" % [chapter, missing])
		boss.free()
		world.free()
	var sounds: Array = root.get_node("SfxPlayer").run_paths()
	_expect("res://assets/audio/sfx/boss/boss_spawn.wav" in sounds and "res://assets/audio/sfx/combat/enemy_death.wav" in sounds, "los sonidos de la partida se precargan")
	_state.current_stage_context = {}
	_reset_run_state()

# --- Guardado en la nube ---------------------------------------------------------

func _cloud_script() -> GDScript:
	return load("res://scripts/systems/cloud_save.gd")

## Un teléfono de mentira: CloudSave propio sobre la nube compartida `cloud`.
func _make_phone(cloud: Object) -> Node:
	var phone: Node = _cloud_script().new()
	phone._use_timers = false
	phone.can_sync = func(): return true
	phone.use_backend(cloud)
	return phone

## El progreso guardado en cada teléfono (GameState hace de los dos).
func _swap_profile(data: Dictionary) -> Dictionary:
	var before: Dictionary = _through_json(_state.save_payload())
	_state.load_data(data)
	return before

func _synced(phone: Node) -> void:
	phone.sync()
	await process_frame
	await process_frame

func _test_nube_perfil() -> void:
	_reset_run_state()
	var real: Dictionary = _swap_profile({"level": 7, "gold": 50, "music_volume": 0.3, "language": "en"})
	var profile: Dictionary = _through_json(_state.cloud_profile())
	_expect(not profile.has("active_run") and not profile.has("music_volume") and not profile.has("cloud"), "no viajan la partida a medias ni los ajustes")
	var print_before: String = _state.progress_fingerprint()
	_state.energy_timestamp += 500.0
	_expect(_state.progress_fingerprint() == print_before, "el paso del tiempo no cuenta como progreso")
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.progress_fingerprint() == print_before, "cerrar y abrir tampoco")
	_state.gold += 1
	_expect(_state.progress_fingerprint() != print_before, "una moneda sí")
	_expect(not _state.is_fresh_profile(), "un progreso de nivel 7 no es nuevo")
	_state.load_data({"level": 2, "music_volume": 0.8})
	_use_test_save()
	_expect(_state.adopt_cloud_profile(profile, {"ids": ["a"]}), "toma la copia")
	_expect(_state.level == 7 and is_equal_approx(_state.music_volume, 0.8), "cambia el progreso y conserva los ajustes del teléfono")
	_expect(int(_state._read_save().get("level", 0)) == 7, "queda guardado")
	var backup := TEST_SAVE[0].get_basename() + ".antes_de_nube.json"
	_expect(int(_state._read_save_file(backup).get("level", 0)) == 2, "y el progreso anterior queda en un respaldo")
	_state.load_data({"level": 3})
	_state._temp_path = BAD_TEMP
	_expect(not _state.adopt_cloud_profile(profile, {"ids": ["a"]}) and _state.level == 3, "si no se puede guardar, no cambia nada")
	_restore_real_save()
	DirAccess.remove_absolute(backup)
	_state.load_data({})
	_expect(_state.is_fresh_profile(), "una instalación nueva se reconoce")
	_state.load_data(real)

func _test_nube_compras() -> void:
	_reset_run_state()
	var offer: Dictionary = _state.GEM_OFFERS[0]
	var id := str(offer.id)
	var real: Dictionary = _swap_profile({"level": 4, "gems": 10})
	_state.grant_store_offer(id, "tok-comun")
	var cloud: Dictionary = _through_json(_state.cloud_profile())
	_state.grant_store_offer(id, "tok-telefono")
	_state.adopt_cloud_profile(cloud, {"ids": ["a"]})
	_expect(_state.gems == 10 + 2 * int(offer.amount), "la compra que solo tenía el teléfono se vuelve a entregar, la común no")
	_expect("tok-telefono" in _state.processed_purchases and _state.purchase_log.size() == 2, "y queda registrada")
	_expect(_state.progress_fingerprint() != str(_state.cloud_state["fingerprint"]), "así que falta subirla")
	var gems: int = _state.gems
	_state.absorb_purchases({"tok-telefono": id, "tok-raro": "producto_inexistente", "": id})
	_state.absorb_purchases("dañado")
	_expect(_state.gems == gems and _state.processed_purchases.size() == 2, "ni repetidas, ni desconocidas, ni dañadas")
	_state.load_data(real)

func _test_nube_sincroniza() -> void:
	_reset_run_state()
	var cloud: Object = _cloud_script().SimulatedCloud.new("")
	cloud.signed_in = true
	var real: Dictionary = _swap_profile({})
	var phone_a := _make_phone(cloud)
	await process_frame
	await _synced(phone_a)
	_expect(cloud.content.is_empty(), "un juego sin empezar no se copia")
	_state.level = 5
	_state.run_stats["lifetime_kills"] = 10
	await _synced(phone_a)
	_expect(not cloud.content.is_empty(), "con progreso, sí")
	_expect(phone_a.last_copy_at() == 0.0, "pero no se da por hecha hasta volver a leerla")
	cloud.pending = true
	await _synced(phone_a)
	_expect(phone_a.last_copy_at() == 0.0, "ni mientras Google no la subió")
	cloud.pending = false
	var first: PackedByteArray = cloud.content
	await _synced(phone_a)
	_expect(phone_a.last_copy_at() > 0.0 and cloud.content == first, "confirmada, y sin cambios no se sube otra vez")
	# Reinstalación: teléfono vacío, misma cuenta.
	var saved_a := _swap_profile({})
	phone_a.can_sync = func(): return false # apagado: comparten la misma nube de mentira
	var phone_b := _make_phone(cloud)
	var replaced := [0]
	phone_b.profile_replaced.connect(func(): replaced[0] += 1)
	await process_frame
	await _synced(phone_b)
	_expect(_state.level == 5 and replaced[0] == 1, "una instalación nueva recupera el progreso sola")
	_state.level = 6
	await _synced(phone_b)
	# El primer teléfono no jugó desde su copia: toma la nueva sin preguntar.
	_swap_profile(saved_a)
	phone_a.can_sync = func(): return true
	await _synced(phone_a)
	_expect(_state.level == 6 and phone_a.status == phone_a.Status.READY, "un teléfono sin cambios propios se pone al día solo")
	# Una subida que Google perdió se repite.
	var before: PackedByteArray = cloud.content
	_state.level = 7
	await _synced(phone_a)
	cloud.content = before
	await _synced(phone_a)
	_expect(int(phone_a.decode(_cloud_json(cloud))["profile"]["level"]) == 7, "una subida perdida se repite")
	# En plena partida no se toca nada.
	phone_a.can_sync = func(): return false
	_state.level = 8
	before = cloud.content
	await _synced(phone_a)
	_expect(cloud.content == before, "durante una partida no sincroniza")
	phone_a.free()
	phone_b.free()
	_state.load_data(real)

func _cloud_json(cloud: Object) -> String:
	return JSON.stringify({"content": Array(cloud.content), "metadata": {"hasChangePending": cloud.pending}})

func _test_nube_elige() -> void:
	_reset_run_state()
	var real: Dictionary = _swap_profile({})
	for pick in ["cloud", "phone"]:
		var cloud: Object = _cloud_script().SimulatedCloud.new("")
		cloud.signed_in = true
		_state.load_data({"level": 9, "gems": 0})
		_state.grant_store_offer(str(_state.GEM_OFFERS[0].id), "tok-otro")
		var other := _make_phone(cloud)
		await process_frame
		await _synced(other)
		other.can_sync = func(): return false
		_state.load_data({"level": 3, "gems": 1})
		var phone := _make_phone(cloud)
		var asked := [0]
		phone.choice_needed.connect(func(): asked[0] += 1)
		await process_frame
		await _synced(phone)
		var before: PackedByteArray = cloud.content
		await _synced(phone)
		_expect(phone.status == phone.Status.CHOICE and asked[0] == 1, "dos progresos distintos: pregunta, una sola vez")
		_expect(_state.level == 3 and cloud.content == before, "y no toca nada hasta que elija")
		_expect(int(phone.choice_summary().get("level", 0)) == 9, "muestra el de la nube")
		if pick == "cloud":
			phone.choose_cloud()
			_expect(_state.level == 9, "elige la nube: queda ese progreso")
		else:
			phone.choose_phone()
			_expect(_state.level == 3 and _state.gems == 1 + int(_state.GEM_OFFERS[0].amount), "elige el teléfono: sigue el suyo, más la compra del otro")
			_expect(int(phone.decode(_cloud_json(cloud))["profile"]["level"]) == 3, "y la nube guarda ese")
		await _synced(phone)
		_expect(phone.status == phone.Status.READY, "no vuelve a preguntar (%s)" % pick)
		phone.free()
		other.free()
	_state.load_data(real)

## Nada ilegible pisa el progreso ni se pisa en la nube.
func _test_nube_copias_raras() -> void:
	_reset_run_state()
	var real: Dictionary = _swap_profile({"level": 4})
	var cloud: Object = _cloud_script().SimulatedCloud.new("")
	cloud.signed_in = true
	var phone := _make_phone(cloud)
	await process_frame
	await process_frame
	_expect(phone.decode("null")["kind"] == "none" and phone.decode('{"content":[]}')["kind"] == "none", "sin copia")
	for json in ["", "{", "[]", "{}", '{"content":[-3,400]}', '{"content":["a"]}', '{"content":[72,111,108,97]}']:
		_expect(phone.decode(json)["kind"] == "broken", "ilegible: %s" % json)
	var good: PackedByteArray = phone.encode("x")
	_expect(good.size() < 100000 and Array(good).all(func(b): return b >= 32 and b < 127), "la copia es texto simple")
	cloud.content = good.slice(0, good.size() / 2)
	var cut: PackedByteArray = cloud.content
	await _synced(phone)
	_expect(phone.status == phone.Status.ERROR and cloud.content == cut and _state.level == 4, "una copia cortada no se usa ni se pisa")
	var envelope := {"format": 1, "id": "nueva", "saved_at": 1, "profile": {"save_version": 99, "level": 50}}
	cloud.content = Marshalls.raw_to_base64(JSON.stringify(envelope).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)).to_ascii_buffer()
	await _synced(phone)
	_expect(phone.status == phone.Status.OUTDATED and _state.level == 4, "una copia de una versión más nueva se respeta")
	phone._busy = true
	phone._fail()
	phone._on_loaded("null")
	_expect(phone.status == phone.Status.ERROR, "una respuesta fuera de tiempo se ignora")
	phone.free()
	_state.load_data(real)

## La búsqueda por zonas no puede perderse a ningún enemigo que la búsqueda
## completa encontraría, tampoco si se movió un poco desde que se armó.
func _test_enemigos_cercanos() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	seed(5)
	for i in 120:
		world._spawn_enemy_at(Vector2(randf_range(-500, 500), randf_range(-500, 500)), i % 5)
	world._rebuild_projectile_enemy_grid()
	for enemy in world.enemies:
		enemy.global_position += Vector2.from_angle(randf() * TAU) * 10.0
	var missed := 0
	var found := 0
	for i in 200:
		var at := Vector2(randf_range(-500, 500), randf_range(-500, 500))
		var radius := randf_range(10.0, 120.0)
		var near: Array = world.enemies_near(at, radius)
		for enemy in world.enemies:
			if enemy.global_position.distance_to(at) <= radius:
				found += 1
				if enemy not in near:
					missed += 1
	_expect(found > 100 and missed == 0, "la búsqueda por zonas encuentra a todos (%d, faltan %d)" % [found, missed])
	_drop_world(world)
	_reset_run_state()

## Por archivo y no por clase: este script se compila antes que los autoloads.
func _children_of(world: Node, component: String) -> Array:
	var script: Script = load("res://scripts/components/%s.gd" % component)
	return world.get_children().filter(func(n): return n.get_script() == script)

## Todas las áreas en el suelo pasan por la misma capa, que las mezcla una vez.
func _test_areas_superpuestas() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.skills = {"fire": 3, "blizzard": 3}
	world._refresh_powers()
	world._trigger_blizzard(3)
	world._spawn_poison_pool(Vector2(40, 0), 2)
	world._spawn_poison_pool(Vector2(60, 0), 2)
	world._spawn_meteor(Vector2(50, 0), 50.0, 10, 0.7)
	world.spawn_ring(Vector2.ZERO, Color.WHITE, 60.0, 0.3, 4.0, true)
	var layers := _children_of(world, "area_layer")
	_expect(layers.size() == 1, "hay una sola capa de áreas")
	layers[0]._process(0.0)
	# The meteor marks the ground with its own arcane circle, not a tint.
	_expect(layers[0].visible and layers[0]._areas.size() == 5, "entran aura, ventisca, charcos y anillo; el meteoro usa su círculo (%d)" % layers[0]._areas.size())
	var sorted := true
	for i in range(1, layers[0]._areas.size()):
		sorted = sorted and layers[0]._areas[i - 1].radius >= layers[0]._areas[i].radius
	_expect(sorted, "las más chicas se pintan encima")
	_drop_world(world)
	_reset_run_state()

func _test_meteoro_en_el_suelo() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._spawn_meteor(Vector2(400, 0), 50.0, 10, 0.7, true)
	var meteor: Node = _children_of(world, "meteor_strike")[0]
	_expect(meteor.z_index > 0, "la roca cae por encima de los enemigos")
	meteor._physics_process(0.8)
	var rings := _children_of(world, "fx_ring")
	_expect(meteor.z_index < 0 and rings.size() == 3 and rings.all(func(r): return r.z_index < 0), "la explosión y sus anillos quedan debajo de los enemigos")
	_expect(world.sparks._pos.is_empty() and not world.ground_sparks._pos.is_empty(), "las chispas también")
	_drop_world(world)
	_reset_run_state()

func _test_familiar_apunta() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	for enemy in world.enemies:
		enemy.free()
	world.enemies.clear()
	world.skills = {"familiar": 1}
	world._refresh_powers()
	var familiar: Node = world._familiars[0]
	world._spawn_enemy_at(Vector2(-150, -120), 0)
	var enemy: Node2D = world.enemies[0]
	for i in 60:
		familiar._physics_process(1.0 / 60.0)
	var wanted: float = familiar.global_position.angle_to_point(enemy.global_position)
	_expect(absf(angle_difference(familiar._look_angle, wanted)) < 0.15, "el familiar mira al enemigo que ataca")
	enemy.free()
	world.enemies.clear()
	for i in 60:
		familiar._physics_process(1.0 / 60.0)
	_expect(absf(angle_difference(familiar._look_angle, PI)) < 0.05, "sin enemigos se endereza mirando al mismo lado")
	_drop_world(world)
	_reset_run_state()

## Enfriamiento acelera las habilidades y el ataque básico; Celeridad ya no
## existe y lo guardado con ella no se pierde.
func _test_enfriamiento() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._equip = {}
	world._run_upgrades = {"cooldown": 3}
	_expect(is_equal_approx(world.cooldown_multiplier(), 0.91) and is_equal_approx(world.attack_speed_multiplier(), 0.91), "la mejora permanente acelera habilidades y ataque básico")
	world._run_upgrades = {}
	world.skills["familiar"] = 1
	world.passives = {"cooldown": 2}
	world._refresh_powers()
	_expect(is_equal_approx(world.cooldown_multiplier(), 0.88) and is_equal_approx(world.attack_speed_multiplier(), 0.88), "la pasiva acelera habilidades y ataque básico")
	_expect(is_equal_approx(world._familiars[0].fire_interval, 1.2 * 0.88), "y también el Familiar")
	var snapshot: Dictionary = _through_json(world.capture_snapshot())
	_drop_world(world)
	snapshot["world"]["passives"] = {"haste": 2, "might": 1, "cooldown": 1}
	_state.begin_stage(STAGE_ONE)
	world = _make_world(snapshot)
	_expect(world.passives == {"cooldown": 3, "might": 1}, "una partida guardada pasa su Celeridad a Enfriamiento (%s)" % world.passives)
	_drop_world(world)
	_reset_run_state()
	var catalogue = load("res://scripts/data/upgrade_catalog.gd")
	_expect(not catalogue.has("haste") and catalogue.refund("haste", 3) == 1320 and catalogue.refund("haste", 99) == 1320, "se devuelve lo pagado por Celeridad, sin pasarse del máximo")
	var before: Dictionary = _state.save_payload().duplicate(true)
	var old: Dictionary = before.duplicate(true)
	old["gold"] = 50
	old["permanent_upgrades"] = {"haste": 2, "area": 1}
	_state.load_data(old)
	_expect(_state.gold == 50 + 660 and _state.permanent_upgrades == {"area": 1}, "al cargar, Celeridad se cambia por su oro")
	_state.load_data(_state.save_payload().duplicate(true))
	_expect(_state.gold == 710, "y el oro se devuelve una sola vez")
	_state.load_data(before)

## Debug CAMBIAR: the chosen ability leaves and the chosen one takes its slot;
## invalid choices change nothing.
func _test_debug_swap() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	for id in ["daggers", "orbital", "chain", "vitality", "vitality"]:
		world._apply_upgrade(id)
	world._refresh_powers()
	var weapon: String = world.own_weapon_id()
	var max_hp: int = world.player.max_hp
	_expect(world.debug.swappable(true) == ["daggers", "orbital", "chain"], "se pueden cambiar las activas, no el arma")
	_expect("chain" not in world.debug.swap_candidates("orbital") and "might" not in world.debug.swap_candidates("orbital"), "entran solo activas que no tenés")
	_expect(world.debug.swap("orbital", "meteor"), "cambia Lunas por Meteoros")
	_expect(world.skills.keys() == [weapon, "daggers", "meteor", "chain"] and world.skills["meteor"] == 1, "la nueva ocupa el mismo casillero a nivel 1")
	_expect(not is_instance_valid(world._orbital_wave), "las lunas desaparecen")
	_expect(not world.debug.swap("orbital", "slash"), "no cambia una que no tenés")
	_expect(not world.debug.swap("daggers", "chain"), "no entra una que ya tenés")
	_expect(not world.debug.swap("daggers", "might"), "no entra una pasiva por una activa")
	_expect(not world.debug.swap(weapon, "slash"), "el arma no se cambia")
	_expect(world.debug.swap("vitality", "might"), "cambia Vitalidad por Fuerza")
	_expect(world.player.max_hp == max_hp - 2 * world.VITALITY_HP, "se va la vida que daba Vitalidad")
	_drop_world(world)
	_reset_run_state()

## Élite / mini-boss chests: two different bonuses, no abilities, applied to
## the run's stats and kept by the saved run.
func _test_cofre_bonos() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var skills_before: Dictionary = world.skills.duplicate()
	for i in 2:
		world.run_bonuses = {}
		world._open_chest(false)
		_expect(world.run_bonuses.size() == 2, "el cofre da 2 bonos distintos")
		for id in world.run_bonuses:
			_expect(world.run_bonuses[id] == world.CHEST_BONUSES[id]["value"], "valor del bono %s" % id)
		_expect(world._floating_text.lines.size() == 3, "el texto flotante muestra los 2 bonos y el oro")
	# A ready evolution is left for the level-up cards.
	world.skills["fire"] = 5
	world.passives["vitality"] = 5
	skills_before["fire"] = 5
	for i in 20:
		world._open_chest(false)
	_expect(world.skills == skills_before and world.passives == {"vitality": 5} and world.evolved.is_empty(), "el cofre no da habilidades ni evoluciones")
	world.run_bonuses = {}
	var stats := func() -> Dictionary:
		return {"damage": world.damage_multiplier(), "move_speed": world.speed_multiplier(), "attack_speed": -world.attack_speed_multiplier(),
			"crit_damage": world.crit_multiplier(), "crit_chance": world.crit_chance(), "armor": world.armor_block_chance(), "area": world.area_multiplier(),
			"gold": world.gold_multiplier(), "xp": world.xp_multiplier(), "pickup": world.pickup_radius() / 80.0}
	var base: Dictionary = stats.call()
	for id in world.CHEST_BONUSES:
		world.run_bonuses = {id: 10.0}
		var now: Dictionary = stats.call()
		for other in base:
			_expect(is_equal_approx(now[other] - base[other], 0.1 if other == id else 0.0), "el bono %s solo cambia su estadística (%s)" % [id, other])
	world.run_bonuses = {"damage": 8.0, "area": 4.0}
	var snapshot := _through_json(world.capture_snapshot())
	snapshot["world"]["bonuses"]["inventado"] = 50.0
	_drop_world(world)
	var resumed := _make_world(snapshot)
	_expect(resumed.run_bonuses == {"damage": 8.0, "area": 4.0}, "los bonos vuelven al reanudar la partida")
	_drop_world(resumed)
	_reset_run_state()

## Runas: mayores en el cofre del mini-jefe, chicas al subir con todo al máximo.
func _test_runas() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._equip = {}
	world._run_upgrades = {}
	_state.screen = "playing"
	for stat in world.RUNES:
		var big: float = world.rune_value(world.RUNE_BIG + stat)
		_expect(big >= 15.0 or (stat == "amount" and big == 1.0), "la runa mayor de %s da 15 o más" % stat)
		_expect(UpgradeCatalog.icon(world.RUNES[stat].icon) != null, "%s tiene ícono" % stat)
	world._open_chest(true)
	var options: Array = Array(world.current_level_up_options)
	_expect(_state.screen == "level_up" and options.size() == 3 and options.all(func(o): return world.is_big_rune(o)), "el cofre del mini-jefe ofrece 3 runas mayores")
	_expect(options[0] != options[1] and options[1] != options[2] and options[0] != options[2], "distintas")
	_expect(world.run_bonuses.is_empty(), "y nada más hasta elegir")
	var ui: CanvasLayer = load("res://scripts/ui.gd").new()
	root.add_child(ui)
	ui.setup(world)
	ui.show_level_up()
	_expect(ui.panel != null, "el panel de runas se arma")
	ui.free()
	world.skip_level_up()
	_expect(_state.screen == "level_up" and world.pending_runes == 1, "la runa del cofre no se saltea")
	_expect(not world.banish_option(options[0]), "ni se descarta")
	var rerolls: int = world.rerolls
	_expect(not world.reroll_power_choices() and world.rerolls == rerolls and Array(world.current_level_up_options) == options, "ni se cambia")
	# Con un nivel también pendiente: primero la runa, después el nivel, sin perder ninguno.
	world.pending_levels = 1
	var saved: Dictionary = _through_json(world.capture_snapshot())
	var picked: String = world.current_level_up_options[0]
	world.choose_power(picked)
	_expect(world.run_bonuses == {world.rune_stat(picked): world.rune_value(picked)}, "la runa elegida suma lo suyo")
	_expect(world.pending_runes == 0 and world.pending_levels == 1 and not world.is_rune(world.current_level_up_options[0]), "y sigue la subida de nivel")
	_drop_world(world)
	_state.screen = "menu"
	_state.active_run = saved
	var resumed := _make_world(_state.prepare_resume())
	_expect(resumed.pending_runes == 1 and resumed.pending_levels == 1 and resumed.current_level_up_options[0] == picked, "al reanudar vuelve la misma elección")
	resumed._choice_locked = false
	resumed.choose_power(picked)
	_drop_world(resumed)
	# Todo al máximo.
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	world = _make_world()
	world._equip = {}
	world._run_upgrades = {}
	_state.screen = "playing"
	world.skills = {world.own_weapon_id(): 5, "fire": 5, "chain": 5, "meteor": 5}
	for id in ["fire", "chain", "meteor", world.own_weapon_id()]:
		world.evolved.append(id)
	for id in ["might", "area", "duration", "regen"]:
		world.passives[id] = AbilityCatalog.passive_max_level(id)
	var gold: int = _state.gold
	world.add_xp(world.XP_PER_LEVEL)
	options = Array(world.current_level_up_options)
	_expect(_state.screen == "level_up" and options.size() == 3 and options.all(func(o): return world.is_rune(o) and not world.is_big_rune(o)), "con todo al máximo, el nivel ofrece runas chicas")
	_expect(not options.has(world.RUNE_SMALL + "amount") and _state.gold == gold, "sin proyectil extra ni oro de consuelo")
	world.skip_level_up()
	_expect(not world.reroll_power_choices() and not world.banish_option(options[0]) and _state.screen == "level_up" and Array(world.current_level_up_options) == options, "las runas chicas tampoco se cambian, saltean ni descartan")
	world.choose_power(options[0])
	_expect(_state.screen == "playing" and world.run_bonuses.size() == 1, "se elige una y sigue la partida")
	# Cada runa mueve su estadística.
	world.run_bonuses = {}
	var before := [world.cooldown_multiplier(), world.amount_bonus(), world.proj_speed_multiplier()]
	world.run_bonuses = {"cooldown": 15.0, "amount": 1.0, "proj_speed": 20.0}
	_expect(is_equal_approx(world.cooldown_multiplier(), before[0] - 0.15) and world.amount_bonus() == before[1] + 1 and is_equal_approx(world.proj_speed_multiplier(), before[2] + 0.2), "enfriamiento, proyectil y velocidad de proyectil")
	world.run_bonuses = {"cooldown": 90.0}
	for i in 20:
		_expect(not world._roll_runes(true).has(world.RUNE_BIG + "cooldown"), "al tope de enfriamiento ya no se ofrece")
	_drop_world(world)
	_reset_run_state()

## Amplitud adds projectiles to the abilities, never to the basic attack.
func _test_amplitud_sin_ataque_basico() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._run_upgrades = {}
	var stats := AbilityCatalog.weapon_stats(5)
	var daggers_before: int = world.dagger_count(5)
	var shots_before: int = world.weapon_shot_count(stats, "")
	world.passives["amount"] = 2
	world._run_upgrades = {"amount": 1}
	_expect(world.weapon_shot_count(stats, "") == shots_before, "el ataque básico no gana proyectiles")
	_expect(world.weapon_shot_count(stats, "volley") == shots_before + 2, "Lluvia de Flechas sigue sumando 2")
	_expect(world.dagger_count(5) == daggers_before + 3, "las dagas sí ganan los 3")
	_drop_world(world)
	_reset_run_state()

## A coin is 1 gold; bonuses add up in fractions and survive a saved run.
func _test_oro_por_moneda() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._equip = {}
	world.run_bonuses = {}
	var enemy: Node = world._spawn_enemy_at(Vector2(300, 0), 0)
	_expect(enemy.gold_value == 1, "un enemigo común suelta 1 moneda")
	enemy.make_elite(1)
	_expect(enemy.gold_value == 3, "un élite suelta 3")
	var gold_before: int = _state.gold
	world._run_upgrades = {}
	world._collect_coins(1)
	_expect(_state.gold == gold_before + 1, "una moneda da 1 de oro")
	world._run_upgrades = {"greed": 1}
	for i in 9:
		world._collect_coins(1)
	_expect(_state.gold == gold_before + 10, "9 monedas con +10 % dan 9 (lo que sobra espera)")
	world._collect_coins(1)
	_expect(_state.gold == gold_before + 12, "la décima da 2: 10 monedas con +10 % dan 11")
	world._collect_coins(5)
	var saved: Dictionary = _through_json(world.capture_snapshot())
	_expect(is_equal_approx(float(saved["world"]["gold_fraction"]), world._gold_fraction), "la fracción se guarda con la partida")
	world.spawn_gold(Vector2(-200, 0), 1)
	var orb: Node = world.orbs.back()
	_expect(orb.value == 1, "la moneda del suelo vale 1")
	_state.gold = gold_before
	_drop_world(world)
	_reset_run_state()

## player.gd's BASE_MAX_HP (the class can't be named here: it needs the autoloads).
const PLAYER_BASE_HP := 10

## Mages: 3 red hearts and a shield that absorbs one hit (and doesn't recharge).
func _test_escudo_de_magos() -> void:
	_reset_run_state()
	var mages: Array = []
	for data in CharacterCatalog.load_all():
		if data.start_shield > 0:
			mages.append(str(data.id))
			_expect(PLAYER_BASE_HP + data.hp_modifier == 6 and data.weapon == "baculo", "%s: 3 corazones de base y báculo" % data.display_name)
		_expect(PLAYER_BASE_HP + data.hp_modifier >= 6 and PLAYER_BASE_HP + data.hp_modifier <= 12, "%s: entre 3 y 6 corazones de base" % data.display_name)
	_expect(mages == ["variante_01", "variante_02", "variante_03", "variante_04", "variante_06", "variante_12"], "los magos son los 6 del báculo")
	var hero_before: StringName = _state.selected_character_id
	_state.selected_character_id = &"variante_01"
	_state.begin_stage(STAGE_ONE)
	var shields_before: int = _state.permanent_health
	_state.set_upgrade_level("health", 3)
	var world := _make_world()
	_expect(world.hero_shield == 4, "la mejora Escudos suma 3 al del mago")
	_drop_world(world)
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	_state.set_upgrade_level("health", 0)
	world = _make_world()
	_state.set_upgrade_level("health", shields_before)
	var expected: int = maxi(2, PLAYER_BASE_HP + _state.get_equipped_bonus("health") - 4)
	_expect(world.player.max_hp == expected and world.player.hp == expected, "Vaelor empieza con 3 corazones más su equipo (%d)" % expected)
	_expect(world.hero_shield == 1 and world.shield_charges() == 1, "y con un escudo")
	_expect(is_instance_valid(world._aegis_bubble), "el escudo se ve alrededor del héroe")
	_state.screen = "playing"
	world.player.damage(1)
	_expect(world.player.hp == expected and world.hero_shield == 0, "el primer golpe lo absorbe el escudo")
	world.player.invulnerable = 0.0
	world.player.damage(1)
	_expect(world.player.hp == expected - 1, "el segundo quita medio corazón")
	world.skills["aegis"] = 1
	world.aegis_charges = 1
	world.hero_shield = 1
	world.player.invulnerable = 0.0
	world.player.damage(1)
	_expect(world.aegis_charges == 1 and world.hero_shield == 0, "el escudo del héroe se gasta antes que la Égida")
	world.player.invulnerable = 0.0
	world.player.damage(1)
	_expect(world.aegis_charges == 0 and world.player.hp == expected - 1, "y después la carga de la Égida")
	for level in range(1, 6):
		world.skills["aegis"] = level
		world.aegis_charges = 0
		for i in 5:
			world._tick_aegis(20.0)
		_expect(world.aegis_charges == (2 if level >= 4 else 1), "la Égida de nivel %d junta %d carga(s)" % [level, 2 if level >= 4 else 1])
	world.hero_shield = 1
	var saved: Dictionary = _through_json(world.capture_snapshot())
	_drop_world(world)
	_reset_run_state()
	_state.active_run = saved
	var resumed := _make_world(_state.prepare_resume())
	_expect(resumed.hero_shield == 1, "el escudo que queda vuelve al reanudar")
	_drop_world(resumed)
	_reset_run_state()
	var old: Dictionary = saved.duplicate(true)
	old["world"].erase("hero_shield")
	_state.active_run = old
	resumed = _make_world(_state.prepare_resume())
	_expect(resumed.hero_shield == 0, "un guardado viejo carga sin escudo")
	_drop_world(resumed)
	_reset_run_state()
	_state.selected_character_id = hero_before

## The damage of statuses, shards and meteors goes to whoever caused it, and
## the result screen lists the run's abilities and nothing else.
func _test_habilidades_de_la_partida() -> void:
	_reset_run_state()
	var hero_before: StringName = _state.selected_character_id
	_state.selected_character_id = &"variante_01"
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var weapon: String = world.own_weapon_id()
	var enemy: Node = world._spawn_enemy_at(Vector2(200, 0), 0)
	enemy.hp = 100000
	enemy.max_hp = 100000
	_state.screen = "playing"
	world._apply_hero_guaranteed_status(enemy, AbilityCatalog.weapon_hero(weapon), weapon)
	enemy._tick_status(1.05)
	_expect(int(world.damage_by_source.get(weapon, 0)) > 0 and not world.damage_by_source.has("burn"), "la quemadura de Vaelor cuenta para su arma")
	var saved_enemy: Dictionary = _through_json({"e": enemy.to_snapshot()})["e"]
	_expect(str(saved_enemy["burn"][3]) == weapon, "y quién quema se guarda con el enemigo")
	world._weapon_evo_hit("arma:variante_04", enemy, enemy.global_position, 20, Vector2.RIGHT)
	var shards: Array = world.get_children().filter(func(c): return c.get_script() == world.SkillProjectileScript)
	_expect(not shards.is_empty() and shards.all(func(c): return c.source_id == "arma:variante_04"), "las esquirlas de Luna Rota son de su arma, no de Esquirla Errante")
	world._weapon_evo_hit("arma:variante_03", enemy, enemy.global_position, 20, Vector2.RIGHT)
	var pools: Array = world.get_children().filter(func(c): return c.get_script() != null and str(c.get_script().resource_path).ends_with("poison_pool.gd"))
	_expect(not pools.is_empty() and pools.back().source_id == "arma:variante_03", "los charcos de Peste Negra son de su arma, no del Frasco")
	world.passives["might"] = 2
	world.damage_by_source["shard"] = 500
	world.damage_by_source["bomb"] = 300
	world.end_run(false)
	var summary: Dictionary = _state.last_run_summary
	_expect(summary.get("passives", {}) == {"might": 2}, "el resumen guarda las pasivas")
	var screen: Control = (load("res://scripts/ui/RunResultScreen.gd") as GDScript).new()
	screen.setup(false)
	root.add_child(screen)
	var texts: Array = _label_texts(screen)
	_expect(texts.has(AbilityCatalog.display_name(weapon)), "la pantalla final muestra el arma usada")
	_expect(not texts.has(AbilityCatalog.display_name("shard")) and not texts.has("BOMBA") and not texts.has("QUEMADURAS"), "y nada que no se usó")
	_expect(texts.has("100%"), "su parte del daño es el 100 %")
	_expect(texts.count("NV. 2") == 1, "la pasiva aparece con su nivel")
	root.remove_child(screen)
	screen.free()
	_drop_world(world)
	_reset_run_state()
	_state.selected_character_id = hero_before

func _label_texts(node: Node) -> Array:
	var result: Array = []
	if node is Label:
		result.append(node.text)
	for child in node.get_children():
		result.append_array(_label_texts(child))
	return result

## Every golden weapon has its trait strength and the evolution never makes
## the hit weaker.
func _test_evoluciones_de_armas() -> void:
	for hero in AbilityCatalog.WEAPON_EVOLUTIONS:
		var id: String = AbilityCatalog.WEAPON_PREFIX + str(hero)
		_expect(AbilityCatalog.weapon_evo_damage(id) >= 1.0 and AbilityCatalog.weapon_evo_power(id) > 0.0, "%s: daño ×%s, fuerza %s" % [id, AbilityCatalog.weapon_evo_damage(id), AbilityCatalog.weapon_evo_power(id)])

## Block chance from every source adds up, but never past ARMOR_BLOCK_CAP.
## A world where `hero` holds its own weapon at `level`, with still enemies.
func _duel(hero: String, level: int, spots: Array) -> Node:
	_state.begin_stage(STAGE_ONE)
	var data: CharacterData = load("res://resources/characters/%s.tres" % hero)
	_state.selected_character_id = data.id
	_state.selected_character_sprite_folder = data.sprite_folder
	var world := _make_world()
	world.set_process(false)
	world.set_physics_process(false)
	world._run_upgrades = {}
	world._equip = {}
	world.skills = {world.own_weapon_id(): level}
	for enemy in world.enemies.duplicate():
		enemy.free()
	world.enemies.clear()
	for spot: Vector2 in spots:
		var enemy: Node = world._spawn_enemy_at(world.player.global_position + spot, 0)
		enemy.max_hp = 100000
		enemy.hp = 100000
		enemy.set_physics_process(false)
	return world

func _attack_once(world: Node) -> bool:
	var id: String = world.own_weapon_id()
	return world._fire_weapon(id, AbilityCatalog.weapon_hero(id), AbilityCatalog.weapon_stats(world.skill_level(id)), 1.2)

func _end_duel(world: Node, hero_before: Array) -> void:
	_drop_world(world)
	_reset_run_state()
	_state.selected_character_id = hero_before[0]
	_state.selected_character_sprite_folder = hero_before[1]

func _test_golpe_cuerpo_a_cuerpo() -> void:
	var hero_before := [_state.selected_character_id, _state.selected_character_sprite_folder]
	for hero in ["variante_07", "variante_08", "variante_10", "variante_13", "variante_14"]:
		# In front (left), just behind it, behind the hero, and out of reach.
		var world := _duel(hero, 1, [Vector2(-60, 0), Vector2(-80, 5), Vector2(75, 0), Vector2(-135, 0)])
		var foes: Array = world.enemies.duplicate()
		world.player._facing_right = true
		_expect(_attack_once(world), "%s ataca" % hero)
		_expect(world.projectiles.is_empty(), "%s no dispara nada" % hero)
		_expect(world.player._sprite.animation == "attack" and world.player._sprite.flip_h, "%s mira al enemigo aunque camine al otro lado" % hero)
		var swings := _children_of(world, "melee_swing")
		_expect(swings.size() == 1, "%s da un golpe" % hero)
		_expect(foes[0].hp == foes[0].max_hp, "%s primero levanta el arma" % hero)
		swings[0]._physics_process(0.11)
		_expect(foes[0].hp < foes[0].max_hp and foes[1].hp < foes[1].max_hp, "%s golpea a los dos de adelante" % hero)
		_expect(foes[2].hp == foes[2].max_hp, "%s no golpea a su espalda" % hero)
		_expect(foes[3].hp == foes[3].max_hp, "%s no llega lejos" % hero)
		var after_hit: int = foes[0].hp
		swings[0]._physics_process(0.11)
		_expect(foes[0].hp == after_hit, "%s daña una sola vez por golpe" % hero)
		_end_duel(world, hero_before)
		world = _duel(hero, 1, [Vector2(125, 0)])
		_expect(not _attack_once(world), "%s no ataca a distancia" % hero)
		_end_duel(world, hero_before)
	var world := _duel("variante_07", 3, [Vector2(60, 0)])
	_attack_once(world)
	world._tick_weapon_bursts(1.0)
	_expect(_children_of(world, "melee_swing").size() == 2, "en nivel 3 da dos golpes")
	# The hero died or the enemy vanished during the windup.
	world.enemies[0].free()
	world.enemies.clear()
	for swing in _children_of(world, "melee_swing"):
		swing._physics_process(0.11)
	_expect(true, "un objetivo que desaparece no rompe el golpe")
	_end_duel(world, hero_before)

func _test_dos_punos() -> void:
	var hero_before := [_state.selected_character_id, _state.selected_character_sprite_folder]
	var world := _duel("variante_13", 1, [Vector2(60, 0)])
	_attack_once(world)
	_expect(world.player._sprite.animation == "attack", "empieza con un puño")
	world._tick_weapon_bursts(1.0)
	_expect(world.player._sprite.animation == "attack_b", "y sigue con el otro")
	var punches := _children_of(world, "melee_swing")
	_expect(punches.size() == 2, "dos golpes por ataque")
	var total := 0
	for punch in punches:
		total += int(punch.shot["damage"])
	_expect(total == int(round(world.BASIC_ATTACK_BASE_DAMAGE * world.damage_multiplier())), "entre los dos suman el daño entero (%d)" % total)
	var frames: SpriteFrames = world.player._sprite.sprite_frames
	_expect(frames.get_frame_texture("attack", 1) != frames.get_frame_texture("attack_b", 1), "cada puño tiene su dibujo")
	_end_duel(world, hero_before)

func _test_rayo_del_puno() -> void:
	var hero_before := [_state.selected_character_id, _state.selected_character_sprite_folder]
	var spark_script: Script = load("res://scripts/components/fist_spark.gd")
	for evolved in [false, true]:
		# Next to the fist, further along its line, past the bolt, off to the side and behind.
		var world := _duel("variante_13", 1, [Vector2(-60, 0), Vector2(-200, 10), Vector2(-300, 0), Vector2(-180, 80), Vector2(150, 0)])
		var id: String = world.own_weapon_id()
		if evolved:
			world.evolved.append(id)
		var foes: Array = world.enemies.duplicate()
		_attack_once(world)
		var hits: Array = []
		_children_of(world, "melee_swing")[0]._physics_process(0.11)
		var sparks: Array = world.get_children().filter(func(c): return c.get_script() == spark_script)
		_expect(sparks.size() == 1 and sparks[0].offset.x < -15.0, "el puño chispea del lado del golpe")
		_expect(_children_of(world, "fx_lightning").size() == int(evolved), "el rayo sale solo al evolucionar")
		for foe in foes:
			hits.append(foe.hp < foe.max_hp)
		_expect(hits == [true, evolved, false, false, false], "evolucionado %s: alcanza a %s" % [evolved, hits])
		_end_duel(world, hero_before)
	var world := _duel("variante_07", 1, [Vector2(60, 0)])
	_attack_once(world)
	_children_of(world, "melee_swing")[0]._physics_process(0.11)
	_expect(world.get_children().all(func(c): return c.get_script() != spark_script), "los demás no chispean")
	_end_duel(world, hero_before)

func _test_dos_pistolas() -> void:
	var hero_before := [_state.selected_character_id, _state.selected_character_sprite_folder]
	var world := _duel("variante_11", 1, [Vector2(200, 0)])
	for bonus in [0, 1]:
		world._equip = {"damage": bonus * 0.5}
		_attack_once(world)
		var first: String = world.player._sprite.animation
		world._tick_weapon_bursts(1.0)
		var second: String = world.player._sprite.animation
		_expect(first == "attack" and second == "attack_b", "dispara con una pistola y después con la otra")
		_expect(world.projectiles.size() == 2, "dos balas por ataque")
		var id: String = world.own_weapon_id()
		var whole: int = int(round(world.BASIC_ATTACK_BASE_DAMAGE * world.damage_multiplier())) + 2 * int(round(world._eq("damage"))) 
		var halves: Array = world.projectiles.map(func(p): return p.damage_amount)
		_expect(halves[0] + halves[1] == whole and absi(halves[0] - halves[1]) <= 1, "%s: las dos mitades suman el daño entero (%s de %d)" % [id, halves, whole])
		_expect(world.projectiles[0].position != world.projectiles[1].position, "cada bala sale de su pistola")
		for shot in world.projectiles.duplicate():
			shot.free()
		world.projectiles.clear()
	_end_duel(world, hero_before)
	world = _duel("variante_11", 3, [Vector2(200, 0)])
	_attack_once(world)
	world._tick_weapon_bursts(1.0)
	_expect(world.projectiles.size() == 4, "en nivel 3, dos balas por pistola")
	_end_duel(world, hero_before)
	var frames := CharacterAnimations.build_sprite_frames("variante_11_dos_pistolas (Cinder)", false, true)
	_expect(frames.get_frame_count("walk_right") == 4 and frames.get_frame_count("walk_left") == 4, "camina con 4 cuadros")

func _test_tope_de_bloqueo() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._run_upgrades = {}
	world._equip = {}
	world.run_bonuses = {}
	world.passives["armor"] = 3
	_expect(is_equal_approx(world.armor_block_chance(), 0.24), "debajo del tope suma normal (24 %)")
	world.passives["armor"] = 5
	world._run_upgrades = {"armor": 3}
	world._equip = {"block": 27.65}
	world.run_bonuses = {"armor": 30.0}
	_expect(is_equal_approx(world.armor_block_chance(), world.ARMOR_BLOCK_CAP) and world.ARMOR_BLOCK_CAP < 1.0, "todo junto se queda en el tope (%d %%)" % int(world.ARMOR_BLOCK_CAP * 100.0))
	var blocked := 0
	for i in 400:
		if world.try_block():
			blocked += 1
	_expect(blocked > 190 and blocked < 290, "en la práctica bloquea cerca del 60 %% (%d de 400)" % blocked)
	_drop_world(world)
	_reset_run_state()

## Hearts: permanent Vitalidad up to 6 (the gold of levels 7-10 comes back
## once), armor health doesn't grow with level and the in-run passive gives
## half a heart.
func _test_tope_de_corazones() -> void:
	_expect(UpgradeCatalog.max_level("health") == 3, "Escudos llega hasta el nivel 3")
	var payload: Dictionary = _through_json(_state.save_payload())
	var before: Dictionary = payload.duplicate(true)
	payload["health"] = 10
	payload["gold"] = 1000
	_state.load_data(payload)
	var refund := 0
	for i in range(3, 10):
		refund += UpgradeCatalog.cost("health", i)
	_expect(_state.permanent_health == 3 and _state.gold == 1000 + refund, "un guardado con Vitalidad 10 queda en 3 escudos y recupera %d de oro" % refund)
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.gold == 1000 + refund, "la devolución se paga una sola vez")
	payload["health"] = 2
	_state.load_data(payload)
	_expect(_state.permanent_health == 2 and _state.gold == 1000, "por debajo de 3 no cambia nada")
	_state.set_upgrade_level("health", 10)
	_expect(_state.permanent_health == 3, "no se puede pasar de 3")
	_state.load_data(before)
	var armor := {"main": {"stat": "health", "base": 4.0}, "subs": [{"stat": "area", "base": 10.0}], "level": 60}
	var stats := EquipmentCatalog.item_stats(armor)
	_expect(is_equal_approx(stats["health"], 4.0), "la vida de la armadura no crece con el nivel (legendaria: 2 corazones)")
	_expect(stats["area"] > 10.0, "las demás estadísticas sí crecen")
	_expect(EquipmentCatalog.main_short(armor) == "+4", "la armadura muestra su vida fija")
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	var max_hp: int = world.player.max_hp
	world._apply_upgrade("vitality")
	_expect(world.player.max_hp == max_hp + 1, "la pasiva Vitalidad da medio corazón")
	_drop_world(world)
	_reset_run_state()

## Level-up "EVO:" hint: every evolution still possible in the run. An
## active shows its passive and the passive shows its actives and this
## hero's weapon (not other heroes' weapons), but not one evolved this run.
func _test_pista_de_evolucion() -> void:
	_reset_run_state()
	var saved: Array[String] = _state.discovered_evolutions.duplicate()
	_state.discovered_evolutions.clear()
	_state.selected_character_id = &"variante_01"
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	_expect(world.evolution_hint("poison_bomb") == ["area"], "la activa muestra su pasiva, aunque nunca se haya hecho")
	var for_area: Array[String] = world.evolution_hint("area")
	_expect("poison_bomb" in for_area and "arma:variante_01" in for_area and "arma:variante_14" not in for_area, "la pasiva muestra sus activas y el arma propia, no la de otro héroe (%s)" % str(for_area))
	_expect(for_area[0] == "arma:variante_01", "lo que ya tienes va primero")
	var all_shown := true
	for id: String in AbilityCatalog.ACTIVES:
		if AbilityCatalog.has_evolution(id) and _state.is_ability_unlocked(id):
			all_shown = all_shown and id in world.evolution_hint(AbilityCatalog.evolution_partner(id))
	_expect(all_shown, "cada activa disponible aparece en la pista de su pasiva")
	_state.unlocked_weapons.append("arma:variante_14")
	_expect("arma:variante_14" in world.evolution_hint("area"), "el arma de otro héroe aparece al desbloquearla")
	_state.unlocked_weapons.erase("arma:variante_14")
	world.evolved.append("poison_bomb")
	_expect(world.evolution_hint("poison_bomb").is_empty() and "poison_bomb" not in world.evolution_hint("area"), "lo ya evolucionado en la partida no se muestra")
	_drop_world(world)
	_state.discovered_evolutions.assign(saved)
	_reset_run_state()

## Stats list on the HUD: run + permanent + equipment, only what changed,
## and the setting to hide it survives a save.
func _test_estadisticas_del_hud() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._run_upgrades = {"cooldown": 1}
	world._equip = {"damage_pct": 5.0}
	world.run_bonuses = {}
	world.passives = {"might": 3, "amount": 2, "crit": 1}
	var texts := {}
	for row: Dictionary in world.run_stat_rows():
		texts[str(row["id"])] = str(row["text"])
	_expect(texts.get("damage") == "+35%", "daño suma partida y equipo (%s)" % texts.get("damage"))
	_expect(texts.get("cooldown") == "-3%", "enfriamiento permanente en negativo (%s)" % texts.get("cooldown"))
	_expect(texts.get("amount") == "+2", "amplitud como cantidad (%s)" % texts.get("amount"))
	_expect(texts.get("crit") == "8%", "crítico como probabilidad (%s)" % texts.get("crit"))
	_expect(not texts.has("area") and not texts.has("growth"), "lo que no cambió no aparece")
	_expect(world.stat_value_text(-0.175, "pct") == "-17,5%" and world.stat_value_text(-0.175, "pct", false) == "-17.5%", "decimales con coma en español")
	_drop_world(world)
	var payload: Dictionary = _through_json(_state.save_payload())
	var before: Dictionary = payload.duplicate(true)
	_expect(_state.show_run_stats, "la lista viene activada")
	payload["show_run_stats"] = false
	_state.load_data(payload)
	_expect(not _state.show_run_stats, "desactivarla se guarda")
	payload.erase("show_run_stats")
	_state.load_data(payload)
	_expect(_state.show_run_stats, "un guardado viejo la tiene activada")
	_state.load_data(before)
	_reset_run_state()

## Inicio opens on the furthest unlocked stage, never past the last one.
func _test_inicio_en_ultimo_mapa() -> void:
	_reset_run_state()
	var saved: int = _state.highest_stage_cleared
	_state.highest_stage_cleared = 0
	_expect(_state.last_unlocked_stage() == 1, "sin progreso abre en el mapa 1")
	_state.highest_stage_cleared = 4
	_expect(_state.last_unlocked_stage() == 5, "con 4 superados abre en el 5")
	_state.highest_stage_cleared = _state.STAGE_COUNT
	_expect(_state.last_unlocked_stage() == _state.STAGE_COUNT, "con todo superado abre en el último")
	_state.highest_stage_cleared = 4
	var home: Control = load("res://scenes/screens/HomeScreen.tscn").instantiate()
	root.add_child(home)
	_expect(home.map._selected == 5 and home.map.stage_state(5) == "Siguiente", "la pantalla de inicio muestra la etapa 5 (%d)" % home.map._selected)
	root.remove_child(home)
	home.free()
	_state.highest_stage_cleared = saved
	_reset_run_state()

## The campaign map shows each stage's state and hands over the one tapped.
func _test_mapa_de_campana() -> void:
	_reset_run_state()
	var saved: int = _state.highest_stage_cleared
	_state.highest_stage_cleared = 10
	_expect(_state.is_stage_cleared(10) and not _state.is_stage_cleared(11) and not _state.is_stage_cleared(0), "superadas: hasta la 10")
	var catalog: GDScript = load("res://scripts/data/chapter_catalog.gd")
	_expect(catalog.stage_code(11) == "4-2" and catalog.locked_text(12) == "Supera 4-2 para abrirla", "la bloqueada dice cuál la abre")
	var chosen: Array[int] = []
	var map: Control = load("res://scripts/ui/CampaignMap.gd").new()
	map.play_requested.connect(func(index: int, _heroic: bool): chosen.append(index))
	root.add_child(map)
	var states := {"Superada": 0, "Siguiente": 0, "Bloqueada": 0}
	for index in range(1, 16):
		states[map.stage_state(index)] += 1
		_expect(map.find_child("Stage%d" % index, true, false) is Button, "el mapa tiene la etapa %d" % index)
	_expect(states == {"Superada": 10, "Siguiente": 1, "Bloqueada": 4}, "10 superadas, 1 siguiente y 4 bloqueadas (%s)" % states)
	_expect(map._selected == 11 and not map._sheet.visible, "abre en la etapa que toca, sin ficha")
	(map.find_child("Stage12", true, false) as Button).pressed.emit()
	map._play_selected()
	_expect(map._sheet.visible and chosen.is_empty() and map._play.disabled and not map._cost.visible and map._play.text == "Supera 4-2 para abrirla", "una bloqueada solo dice qué falta")
	# Gestos, con un mapa de tamaño de teléfono.
	map._area.size = Vector2(390, 660)
	map._show_chapter(1, false)
	var spot := func(index: int) -> Vector2: return map._origin + map.stage_position(index) * map._zoom
	var at: Vector2 = spot.call(3)
	map._press(0, at)
	map._drag(0, at + Vector2(0, 60))
	map._release(0, at + Vector2(0, 60), false)
	_expect(map._selected == 12 and not spot.call(3).is_equal_approx(at), "arrastrar mueve el mapa y no toca una etapa")
	at = spot.call(3)
	map._press(0, at)
	map._release(0, at, false)
	_expect(map._selected == 3 and chosen.is_empty(), "tocar una etapa muestra su ficha, sin jugarla todavía")
	var empty: Vector2 = map._origin + (map.ISLES[0] + Vector2(500, 20)) * map._zoom
	map._press(0, empty); map._release(0, empty, false)
	_expect(not map._sheet.visible and not map.close_sheet(), "tocar fuera cierra la ficha")
	var zoom: float = map._zoom
	map._press(0, Vector2(150, 200)); map._press(1, Vector2(250, 200))
	map._drag(1, Vector2(300, 200))
	_expect(is_equal_approx(map._zoom, zoom * 1.5), "separar dos dedos acerca el mapa (%.2f a %.2f)" % [zoom, map._zoom])
	map._release(1, Vector2(300, 200), false); map._release(0, Vector2(150, 200), false)
	_expect(map._selected == 3 and map._touches.is_empty(), "soltar los dos dedos no cuenta como toque")
	map._look_at(map.BOUNDS.get_center(), 0.0, false)
	_expect(not map._sheet.visible and map._zoom < map.FAR_ZOOM, "de lejos se ve el mundo sin la ficha")
	for isle: Vector2 in map.ISLES:
		var seen := Rect2(map._origin + isle * map._zoom, map.ISLE_SIZE * map._zoom)
		_expect(Rect2(Vector2.ZERO, map._area.size).encloses(seen), "la isla entra entera de lejos")
	map._tap(map._origin + (map.ISLES[1] + Vector2(300, 60)) * map._zoom)
	_expect(map._selected == 6, "tocar una isla de lejos muestra una etapa de ese capítulo (%d)" % map._selected)
	_expect(not map._sheet.visible, "y no abre la ficha")
	map._select(3)
	(map.find_child("Play", true, false) as Button).pressed.emit()
	_expect(chosen == [3] and map._cost.visible, "JUGAR pide la etapa elegida y muestra su costo")
	root.remove_child(map)
	map.free()
	var home: Control = load("res://scenes/screens/HomeScreen.tscn").instantiate()
	root.add_child(home)
	home.map._on_stage_pressed(3)
	_expect(home.handle_back() and not home.handle_back(), "Atrás cierra la ficha antes de salir")
	var stage: Dictionary = home.stage_data(11)
	_expect(str(stage["id"]) == "stage_11" and stage["type"] == "stage" and stage["chapter"] == 4 and stage["gold_reward"] == 260 and stage["gems_reward"] == 6, "la etapa lleva sus datos de siempre (%s)" % stage)
	root.remove_child(home)
	home.free()
	_state.highest_stage_cleared = saved
	_reset_run_state()

func _heroic_stage(index: int) -> Dictionary:
	var catalog: GDScript = load("res://scripts/data/chapter_catalog.gd")
	return {"id": "heroic_%02d" % index, "type": "heroic", "index": index, "name": "H%d" % index, "chapter": catalog.chapter_of_stage(index), "level": index, "gold_reward": 100, "gems_reward": 3}

func _play_heroic(index: int, victory: bool) -> void:
	_state.energy = _state.MAX_ENERGY
	_expect(_state.begin_stage(_heroic_stage(index)) and _state.start_run(), "la heroica %d se puede jugar" % index)
	_expect(_state.energy == _state.MAX_ENERGY - _state.ENERGY_COST, "cuesta la energía de siempre")
	_state.screen = "playing"
	_state.finish_run(victory, 10)

## Opens chapter by chapter and never touches the normal progress.
func _test_heroica_progreso() -> void:
	_reset_run_state()
	var before: Dictionary = _state.save_payload().duplicate(true)
	_state.load_data({"level": 20, "highest_stage_cleared": 2})
	_expect(not _state.is_heroic_open() and not _state.begin_stage(_heroic_stage(1)), "cerrada hasta superar el capítulo 1")
	_state.load_data({"level": 20, "highest_stage_cleared": 6, "first_clears": ["stage_1", "dungeon_1"]})
	_expect(_state.is_heroic_open() and _state.heroic_cleared_count() == 0, "un guardado viejo la abre sin nada superado")
	var open := range(0, 17).filter(func(i: int): return _state.is_heroic_unlocked(i))
	_expect(open == [1, 4], "abre la primera de cada capítulo superado (%s)" % [open])
	_play_heroic(4, false)
	_expect(not _state.is_heroic_cleared(4) and _state.highest_stage_cleared == 6, "perder no cambia ningún progreso")
	_play_heroic(4, true)
	_expect(_state.is_heroic_cleared(4) and _state.is_heroic_unlocked(5) and not _state.is_heroic_unlocked(2) and _state.highest_stage_cleared == 6, "ganar abre solo la siguiente de ese capítulo")
	_expect(_state.current_heroic_stage() == 1 and _state.heroic_cleared_in(2) == 1, "la que toca es la primera pendiente")
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.is_heroic_cleared(4) and _state.heroic_cleared_count() == 1, "el progreso se guarda")
	var all := range(1, 16).map(func(i: int): return "heroic_%d" % i)
	_state.load_data({"highest_stage_cleared": 15, "first_clears": all})
	_expect(_state.heroic_cleared_count() == 15 and _state.current_heroic_stage() == 15, "con todo superado queda en la última")
	_state.load_data(before)
	_reset_run_state()

func _test_heroica_premios() -> void:
	_reset_run_state()
	var before: Dictionary = _state.save_payload().duplicate(true)
	_state.load_data({"level": 20, "highest_stage_cleared": 3, "gold": 0, "gems": 0, "upgrades_version": 2})
	var rarities: Array = EquipmentCatalog.RARITY_LABELS.keys()
	for index in [1, 2, 3]:
		var had := [_state.gold, _state.gems, _state.essence, _state.equipment_inventory.size()]
		_play_heroic(index, true)
		var got := [_state.gold - had[0], _state.gems - had[1], _state.essence - had[2], _state.equipment_inventory.size() - had[3]]
		_expect(got == [250, 60, 50, 1 if index == 3 else 0], "primera victoria %d: 100 de oro más el de ganar, 60 gemas, 50 de Esencia y objeto al cerrar el capítulo (%s)" % [index, got])
		_expect(_state.last_run_rewards["first_clear"] and _state.last_run_rewards["essence"] == 50, "el resultado muestra el premio")
	var item: Dictionary = _state.last_run_rewards["items"][0]
	_expect(rarities.find(str(item["rarity"])) >= rarities.find("epic"), "el objeto es épico o mejor (%s)" % item["rarity"])
	var had := [_state.gold, _state.gems, _state.essence, _state.equipment_inventory.size()]
	_play_heroic(3, true)
	_expect([_state.gold - had[0], _state.gems - had[1], _state.essence - had[2], _state.equipment_inventory.size() - had[3]] == [150, 3, 25, 0], "repetir: 50% más de oro, 25 de Esencia y sin otro objeto")
	_state.load_data(before)
	_reset_run_state()

## Every rule changes what it says, and only in its own stages.
func _test_heroica_reglas() -> void:
	_reset_run_state()
	var saved: int = _state.highest_stage_cleared
	var saved_clears: Array = _state.first_clears
	_state.highest_stage_cleared = 15
	_state.first_clears = range(1, 16).map(func(i: int): return "heroic_%d" % i)
	var catalog: GDScript = load("res://scripts/data/chapter_catalog.gd")
	var heroic: GDScript = load("res://scripts/data/heroic_catalog.gd")
	for chapter in 5:
		var pair: Array = heroic.CHAPTER_RULES[chapter]
		_expect([heroic.rules(chapter * 3 + 1), heroic.rules(chapter * 3 + 2), heroic.rules(chapter * 3 + 3)] == [[pair[0]], [pair[1]], pair], "capítulo %d: una, la otra y las dos" % (chapter + 1))
	var normal := {}
	var hard := {}
	for type in ["stage", "heroic"]:
		for index in range(1, 16):
			var data := _heroic_stage(index)
			data["type"] = type
			_state.begin_stage(data)
			_state.screen = "playing"
			var world := _make_world()
			world.elapsed = 180.0
			var enemy: Node = world._spawn_enemy_at(Vector2(400, 0), 0)
			var potions: int = world.pickups.size()
			world.spawn_pickup(Vector2(300, 0), 2)
			var boss: Node = world._create_boss(Vector2(500, 0))
			(normal if type == "stage" else hard)[index] = {
				"hp": enemy.max_hp, "speed": enemy.move_speed, "spawn": world._stage_spawn_interval_mult(), "potion": world.pickups.size() - potions,
				"elite": world._elite_interval(), "hit": range(400).reduce(func(sum, _i): return sum + world.incoming_damage(1), 0) / 400.0, "area": world.incoming_area_damage(2),
				"walk": world.speed_multiplier(), "boss_at": world._boss_time(), "boss_hp": boss.max_hp, "cycle": boss.pattern_cooldown + boss.telegraph_time + boss.recover_time, "warn": boss.telegraph_time}
			_drop_world(world)
			_reset_run_state()
	for index in range(1, 16):
		var a: Dictionary = normal[index]
		var b: Dictionary = hard[index]
		var rules: Array = heroic.rules(index)
		var growth := (1.0 + 180.0 / 90.0 * 1.25) / 3.0 if "escalation" in rules else 1.0
		var name := "%s %s" % [catalog.stage_code(index), rules]
		_expect(absf(b["hp"] - a["hp"] * 1.5 * growth * (1.3 if "hardened" in rules else 1.0)) <= 3.0, "%s: vida enemiga (%d, normal %d)" % [name, b["hp"], a["hp"]])
		_expect(absf(b["boss_hp"] - a["boss_hp"] * 1.5 * growth) <= 5.0, "%s: vida del jefe" % name)
		_expect(is_equal_approx(b["speed"], a["speed"] * (1.15 if "haste" in rules else 1.0)), "%s: velocidad enemiga" % name)
		_expect(is_equal_approx(b["spawn"], normal[15]["spawn"] if index >= 10 else a["spawn"] * (0.7 if "swarm" in rules else 1.0)), "%s: oleadas" % name)
		_expect(a["potion"] == 1 and b["potion"] == (0 if "drought" in rules else 1), "%s: pociones" % name)
		_expect(is_equal_approx(b["elite"], 0.5 if "guards" in rules else 1.0), "%s: élites" % name)
		_expect(absf(b["hit"] - (1.5 if "heavy" in rules else 1.0)) < 0.12 and b["area"] == (3 if "heavy" in rules else 2), "%s: golpes (%.2f, área %d)" % [name, b["hit"], b["area"]])
		_expect(is_equal_approx(b["walk"], a["walk"] * (0.9 if "cold" in rules else 1.0)), "%s: paso del héroe" % name)
		_expect(a["boss_at"] == 900.0 and b["boss_at"] == (720.0 if "ambush" in rules else 900.0), "%s: hora del jefe" % name)
		_expect(is_equal_approx(b["cycle"], a["cycle"] * (0.8 if "fury" in rules else 1.0)) and b["warn"] == a["warn"], "%s: ritmo del jefe, con el mismo aviso (%.2f, normal %.2f)" % [name, b["cycle"], a["cycle"]])
	_state.highest_stage_cleared = saved
	_state.first_clears = saved_clears
	_reset_run_state()

## A saved heroic run comes back with its rules, once.
func _test_heroica_guardada() -> void:
	_reset_run_state()
	var before: Dictionary = _state.save_payload().duplicate(true)
	_state.load_data({"level": 20, "highest_stage_cleared": 15, "first_clears": ["heroic_13", "heroic_14"]})
	_state.begin_stage(_heroic_stage(15))
	_state.start_run()
	var world := _make_world()
	world.elapsed = 200.0
	var enemy: Node = world._spawn_enemy_at(Vector2(400, 0), 0)
	var stats := [enemy.max_hp, enemy.move_speed]
	var boss: Node = world._create_boss(Vector2(500, 0))
	var cooldown: float = boss.pattern_cooldown
	var snapshot := _through_json(world.capture_snapshot())
	_drop_world(world)
	_expect(_state.is_valid_run_snapshot(snapshot), "la partida heroica guardada es válida")
	_state.active_run = snapshot
	_expect(str(_state.resumable_run_summary().get("type", "")) == "heroic", "la tarjeta de Inicio sabe que es heroica")
	var again := _make_world(_state.prepare_resume())
	_expect(again.has_rule("fury") and again.has_rule("escalation"), "vuelve con sus reglas")
	_expect(is_equal_approx(again.boss.pattern_cooldown, cooldown), "el ritmo del jefe no se acorta dos veces")
	_expect(again.enemies.any(func(e): return not e.is_boss and e.max_hp == stats[0] and is_equal_approx(e.move_speed, stats[1])), "los enemigos vuelven iguales")
	_drop_world(again)
	_state.load_data(before)
	_reset_run_state()

## Shooters fire twice in a row, only in the heroic campaign.
func _test_heroica_dos_tiros() -> void:
	_reset_run_state()
	var saved: int = _state.highest_stage_cleared
	_state.highest_stage_cleared = 15
	# By path: naming these classes here would compile them before the autoloads.
	var enemy_script: GDScript = load("res://scripts/components/enemy.gd")
	var shot_script: GDScript = load("res://scripts/components/boss_projectile.gd")
	var kind: int = enemy_script.Archetype.SHOOTER
	for type in ["stage", "heroic"]:
		var data := _heroic_stage(1)
		data["type"] = type
		_state.begin_stage(data)
		_state.screen = "playing"
		var world := _make_world()
		var shooter: Node = world._spawn_enemy_at(world.player.position + Vector2(220, 0), kind)
		var shots := func() -> int: return world.get_children().filter(func(c): return c.get_script() == shot_script).size()
		var twice := 2 if type == "heroic" else 1
		shooter._shoot_clock = shooter.SHOOTER_FIRE_INTERVAL
		shooter._process_shooter(0.01)
		_expect(shots.call() == 1, "%s: primer tiro" % type)
		var copy: Node = enemy_script.new()
		copy.setup(world.player, 1.0, false, kind)
		copy.apply_snapshot(_through_json(shooter.to_snapshot()))
		_expect(copy._second_shot == (type == "heroic"), "%s: guardar entre los dos tiros no pierde el segundo" % type)
		copy.free()
		for i in 30:
			shooter._process_shooter(0.05)
		_expect(shots.call() == twice, "%s: %d por disparo (%d)" % [type, twice, shots.call()])
		for i in 16:
			shooter._process_shooter(0.05)
		_expect(shots.call() == twice * 2, "%s: y otra vez igual en el siguiente (%d)" % [type, shots.call()])
		_drop_world(world)
		_reset_run_state()
	_state.highest_stage_cleared = saved
	_reset_run_state()

func _test_heroica_pantallas() -> void:
	_reset_run_state()
	var before: Dictionary = _state.save_payload().duplicate(true)
	_state.load_data({"level": 20, "highest_stage_cleared": 2})
	var map: Control = load("res://scripts/ui/CampaignMap.gd").new()
	map.heroic = true
	root.add_child(map)
	_expect(not map.heroic, "sin el capítulo 1 superado se ve la normal")
	root.remove_child(map); map.free()
	var home: Control = load("res://scenes/screens/HomeScreen.tscn").instantiate()
	root.add_child(home)
	_expect(home.map.find_child("HeroicTab", true, false) == null, "y la ficha no ofrece la heroica")
	root.remove_child(home); home.free()
	_state.load_data({"level": 20, "highest_stage_cleared": 10, "first_clears": ["heroic_1"]})
	var chosen := []
	map = load("res://scripts/ui/CampaignMap.gd").new()
	map.play_requested.connect(func(index: int, is_heroic: bool): chosen.append([index, is_heroic]))
	root.add_child(map)
	_expect(not map.heroic and map._selected == 11, "abre en la normal")
	map.show_campaign(true)
	_expect(map.heroic and map._selected == 2, "el cambio muestra la heroica que toca")
	_expect(["Superada", "Siguiente", "Bloqueada", "Disponible"] == [1, 2, 3, 4].map(func(i: int): return map.stage_state(i)), "estados de la heroica")
	_expect(map._sheet_rules.text == "Sequía: no caen pociones", "la ficha dice la regla")
	map._select(3)
	_expect(map._sheet_rules.text.split("\n").size() == 2 and map._sheet_prize.text.contains("objeto épico") and map._play.disabled, "la tercera muestra las dos reglas y el objeto")
	map._select(12)
	_expect(map._play.text == "Supera 4-3 en la normal", "la bloqueada dice qué falta (%s)" % map._play.text)
	map._select(4)
	map._play_selected()
	_expect(chosen == [[4, true]], "jugar avisa la campaña")
	map.show_campaign(false)
	_expect(not map.heroic and map._selected == 11 and map.find_children("Stage*", "Button", true, false).size() == 15, "vuelve a la normal sin duplicar etapas")
	root.remove_child(map); map.free()
	home = load("res://scenes/screens/HomeScreen.tscn").instantiate()
	root.add_child(home)
	home.map._on_stage_pressed(4)
	(home.map.find_child("HeroicTab", true, false) as Button).pressed.emit()
	_expect(home.map._selected == 4 and home.map._sheet.visible and not home.map._zoom_box.visible, "elegir heroica en la ficha deja la misma etapa abierta")
	var stage: Dictionary = home.stage_data(4, true)
	_expect(home.map.heroic and stage["type"] == "heroic" and str(stage["modifier_label"]).contains("Endurecidos"), "Inicio cambia a la heroica y su etapa lleva la regla")
	root.remove_child(home); home.free()
	home = load("res://scenes/screens/HomeScreen.tscn").instantiate()
	root.add_child(home)
	_expect(home.map.heroic, "Inicio recuerda la campaña al volver")
	root.remove_child(home); home.free()
	_state.showing_heroic = false
	_state.load_data(before)
	_reset_run_state()

## A run potion heals half a heart (1 unit).
func _test_pocion_medio_corazon() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world.player.max_hp = 10
	world.player.hp = 4
	world.spawn_pickup(world.player.position, 2)
	var potion: Node = world.pickups.back() if not world.pickups.is_empty() else null
	_expect(potion != null, "se crea la poción")
	if potion != null:
		world._collect_pickup(potion)
	_expect(world.player.hp == 5, "la poción cura medio corazón (%d)" % world.player.hp)
	_drop_world(world)
	_reset_run_state()

## Meteors: the arcane circle forms first (1 s; Cataclismo 3 s) between the
## floor and the enemies, and the meteor only lands when it is complete.
func _test_circulo_de_meteoro() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	_state.screen = "playing"
	var world := _make_world()
	_expect(is_equal_approx(world.METEOR_TELEGRAPH, 1.0) and is_equal_approx(world.CATACLYSM_TELEGRAPH, 3.0), "los meteoros tardan 1 s y Cataclismo 3 s")
	for cataclysm: bool in [false, true]:
		var telegraph: float = world.CATACLYSM_TELEGRAPH if cataclysm else world.METEOR_TELEGRAPH
		world._spawn_meteor(world.player.position + Vector2(400, 0), 60.0, 30, telegraph, cataclysm)
		var meteor: Node = world.get_child(world.get_child_count() - 1)
		var circle: Sprite2D = meteor.circle
		_expect(circle != null and not circle.z_as_relative and circle.z_index < 0 and circle.z_index > -98, "el círculo queda sobre el piso y bajo los enemigos (z %d)" % (circle.z_index if circle else 0))
		var steps := int(round(telegraph / 0.1))
		for i in steps - 1:
			meteor._physics_process(0.1)
		_expect(not meteor._landed, "no cae antes de que termine el círculo (%.1f s)" % telegraph)
		var activation: float = meteor._circle_material.get_shader_parameter("activation")
		_expect(activation < 1.0, "el círculo todavía no se activó del todo")
		meteor._physics_process(0.11)
		_expect(meteor._landed, "cae cuando el círculo termina (%.1f s)" % telegraph)
		meteor.queue_free()
	_drop_world(world)
	_reset_run_state()

## The shield's colour follows the charges left (3 red, 2 blue, 1 green),
## flashes on a hit and breaks on the last one.
func _test_escudo_por_cargas() -> void:
	_reset_run_state()
	_state.selected_character_id = &"variante_01"
	_state.begin_stage(STAGE_ONE)
	_state.screen = "playing"
	var world := _make_world()
	world.skills["aegis"] = 5
	world.evolved.append("aegis")
	_expect(world.aegis_max_charges() == 3, "Bastión guarda hasta 3 cargas")
	world.evolved.erase("aegis")
	_expect(world.aegis_max_charges() == 2, "la Égida de nivel 5 sin evolucionar guarda hasta 2")
	world.aegis_charges = 0
	for i in 40:
		world._tick_aegis(1.0)
	_expect(world.aegis_charges == 2, "se recarga hasta 2 y no pasa de ahí")
	world.evolved.append("aegis")
	for i in 40:
		world._tick_aegis(1.0)
	_expect(world.aegis_charges == 3, "con Bastión se recarga hasta 3")
	_expect(world.shield_charges() == 4, "mago con Bastión: 4 cargas, el máximo")
	world._refresh_powers()
	var bubble: Node = world._aegis_bubble
	_expect(bubble != null, "aparece el escudo")
	if bubble == null:
		_drop_world(world)
		return
	bubble._process(0.016)
	var hue := func() -> float: return float(bubble.shield_material.get_shader_parameter("state_hue"))
	_expect(is_equal_approx(hue.call(), 0.99) and bubble.sprite.visible, "4 cargas: rojo")
	world.aegis_charges = 2
	bubble._process(0.016)
	_expect(is_equal_approx(hue.call(), 0.99), "3 cargas: rojo")
	world.aegis_charges = 1
	bubble._process(0.016)
	_expect(is_equal_approx(hue.call(), 0.61) and float(bubble.shield_material.get_shader_parameter("flash")) > 0.0, "2 cargas: azul, con destello")
	world.aegis_charges = 0
	bubble._process(0.016)
	_expect(is_equal_approx(hue.call(), 0.34), "1 carga: verde")
	world.hero_shield = 0
	bubble._process(0.05)
	_expect(bubble.sprite.visible and float(bubble.shield_material.get_shader_parameter("break_progress")) > 0.0, "sin cargas se rompe")
	bubble._process(0.4)
	_expect(not bubble.sprite.visible, "y desaparece al terminar de romperse")
	_drop_world(world)
	_reset_run_state()

## Aura Ígnea: drawn and dealing damage around the hero's feet, 15% bigger.
func _test_aura_en_los_pies() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._run_upgrades = {}
	world._equip = {}
	world.run_bonuses = {}
	world.passives = {}
	world.skills["fire"] = 5
	world._refresh_powers()
	var feet: Vector2 = load("res://scripts/components/player.gd").FEET_OFFSET
	_expect(world._fire_aura.position == feet, "el aura se dibuja en los pies")
	_expect(is_equal_approx(world.fire_aura_radius(), 108.0 * 1.15), "nivel 5: radio 15%% mayor (%.1f)" % world.fire_aura_radius())
	world.evolved.append("fire")
	_expect(is_equal_approx(world.fire_aura_radius(), 108.0 * 1.4 * 1.15), "evolución: radio 15%% mayor (%.1f)" % world.fire_aura_radius())
	_expect(world.fire_aura_center() == world.player.global_position + feet, "el daño sale de los pies")
	world._refresh_powers()
	var ring: Sprite2D = world._fire_aura.ring
	_expect(ring != null and not ring.z_as_relative and ring.z_index < 0 and ring.z_index > -98, "el anillo de fuego queda sobre el piso y bajo los enemigos")
	_expect(is_equal_approx(ring.scale.x * 256.0 * 0.352, world.fire_aura_radius()), "el anillo coincide con el radio de daño")
	_drop_world(world)
	_reset_run_state()

# --- Daño de área, árbol nuevo, tutorial y Arsenal (odd/tasks/mejoras-arbol-tutorial-mazmorra.md) ---

func _test_dano_de_area() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._equip = {}
	world._run_upgrades = {}
	world.hero_shield = 0
	world.aegis_charges = 0
	var player: Node = world.player
	player.max_hp = 10
	player.hp = 10
	player.area_damage()
	_expect(player.hp == 8, "un ataque de área quita 1 corazón (%d)" % player.hp)
	player.area_damage()
	_expect(player.hp == 8, "la invulnerabilidad también vale para el área")
	player.invulnerable = 0.0
	world._run_upgrades = {"steady": 20} # bloqueo seguro
	player.area_damage()
	_expect(player.hp == 7, "bloqueado quita medio corazón (%d)" % player.hp)
	_expect(is_equal_approx(world.armor_block_chance(), 0.0) and world.area_block_chance() >= 1.0, "Firmeza solo bloquea ataques de área")
	_drop_world(world)
	_reset_run_state()

func _test_mejoras_nuevas() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	var world := _make_world()
	world._equip = {}
	world._run_upgrades = {}
	var player: Node = world.player
	player.max_hp = 10
	player.hp = 10
	var base: float = world.damage_multiplier()
	world._run_upgrades = {"fury": 3, "evo_mastery": 3, "thorns": 2}
	_expect(is_equal_approx(world.damage_multiplier(), base), "Furia no suma con la vida llena")
	player.hp = 5
	_expect(is_equal_approx(world.damage_multiplier(), base + 0.18), "Furia: +18% con la mitad de la vida")
	_expect(is_equal_approx(world.evolved_multiplier("slash"), 1.0), "Maestría no toca lo que no evolucionó")
	world.evolved.append("slash")
	_expect(is_equal_approx(world.evolved_multiplier("slash"), 1.18), "Maestría: +18% a lo evolucionado")
	var near: Node2D = world._spawn_enemy_at(player.position + Vector2(100, 0), 0)
	var far: Node2D = world._spawn_enemy_at(player.position + Vector2(400, 0), 0)
	for enemy in [near, far]:
		enemy.max_hp = 1000
		enemy.hp = 1000
	world._thorns()
	_expect(near.hp < 1000 and far.hp == 1000, "Espinas daña solo a los cercanos")
	var regen_up := {"regen": 1}
	world._run_upgrades = regen_up
	player.hp = 2
	var regen: float = world.regen_per_second()
	world._run_upgrades = {"regen": 1, "last_breath": 3}
	_expect(regen > 0.0 and is_equal_approx(world.regen_per_second(), regen * 1.9), "Último aliento: +90% de regeneración con 1 corazón")
	player.hp = 3
	_expect(is_equal_approx(world.regen_per_second(), regen), "y nada por encima de 1 corazón")
	_drop_world(world)
	_reset_run_state()
	_state.set_upgrade_level("wisdom", 2)
	_state.begin_stage(STAGE_ONE)
	world = _make_world()
	_expect(world.level == 3 and world.pending_levels == 2, "Sabiduría 2: empieza en nivel 3 con dos elecciones")
	_drop_world(world)
	_state.load_data({})
	_reset_run_state()

func _test_arbol_reiniciado() -> void:
	var spent: int = UpgradeCatalog.cost("damage", 0) + UpgradeCatalog.cost("damage", 1) + UpgradeCatalog.cost("magnet", 0)
	_state.load_data({"gold": 100, "damage": 2, "permanent_upgrades": {"magnet": 1}})
	_expect(_state.permanent_damage == 0 and _state.get_upgrade_level("magnet") == 0, "el árbol vuelve a cero")
	_expect(_state.gold == 100 + spent, "y devuelve todo el oro (%d de %d)" % [_state.gold - 100, spent])
	_expect(_state.notifications.size() == 1, "con un aviso")
	_state.load_data(_through_json(_state.save_payload()))
	_expect(_state.gold == 100 + spent and _state.notifications.size() == 1, "una sola vez")
	_state.load_data({"gold": 100})
	_expect(_state.gold == 100 and _state.notifications.is_empty(), "sin mejoras compradas no hay aviso")
	_state.load_data({"gold": 0, "damage": 999999999, "permanent_upgrades": {"magnet": -5, "raro": 4}})
	_expect(_state.gold == UpgradeCatalog.cost_between("damage", 0, UpgradeCatalog.max_level("damage")), "un guardado dañado no regala oro de más")
	_state.load_data({})

func _test_tutorial() -> void:
	var tutorial: GDScript = load("res://scripts/data/tutorial_run.gd")
	_reset_run_state()
	_state.load_data({"owned_characters": ["variante_01", "variante_02"], "selected_character_id": "variante_02"})
	var chosen: StringName = _state.selected_character_id
	_state.set_upgrade_level("damage", 3)
	_state.energy = 0
	_expect(_state.begin_stage(tutorial.MAP) and _state.start_run() and _state.energy == 0, "el tutorial no gasta energía")
	_expect(_state.selected_character_id == &"variante_01", "se juega con el primer héroe")
	_expect(str(_state.save_payload()["selected_character_id"]) == str(chosen), "en el guardado sigue el héroe elegido")
	var world := _make_world()
	_expect(world._up("damage") == 0 and is_equal_approx(world._boss_time(), 285.0), "sin mejoras permanentes y con el jefe a los 4:45")
	# Siguiendo la carta marcada se llega a la evolución con los niveles garantizados.
	var picks := 0
	while not world.is_evolved(tutorial.weapon()) and picks < 30:
		world.pending_levels = 1
		_state.screen = "playing"
		world._open_pending_level_up()
		var piece: String = tutorial.next_piece(world)
		if piece not in world.current_level_up_options:
			break
		world._choice_locked = false
		world.choose_power(piece)
		picks += 1
	_expect(world.is_evolved(tutorial.weapon()) and picks <= tutorial.level_floor(tutorial.BOSS_TIME) - 1, "la guía llega a FÉNIX antes del jefe (%d elecciones)" % picks)
	_state.screen = "playing"
	# Se puede guardar y retomar, siempre con el héroe del tutorial.
	_expect(world.suspend(), "se puede guardar y salir")
	var saved: Dictionary = _through_json(_state.active_run)
	_drop_world(world)
	_state.return_hero()
	_expect(_state.selected_character_id == chosen, "al salir vuelve el héroe elegido")
	_state.screen = "menu"
	_state.active_run = saved
	world = _make_world(_state.prepare_resume())
	_expect(world.is_tutorial() and _state.selected_character_id == &"variante_01" and world.is_evolved(tutorial.weapon()), "al retomarlo sigue igual")
	var gold: int = _state.gold
	var gems: int = _state.gems
	var plays: int = int(_state.run_stats.get("lifetime_kills", 0))
	world.kills = 50
	_state.screen = "playing"
	world.end_run(true)
	_expect(_state.gold == gold + _state.FIRST_CLEAR_BONUS_GOLD and _state.gems == gems + _state.FIRST_CLEAR_GEMS and _state.has_won_tutorial(), "la primera victoria paga")
	_expect(int(_state.run_stats.get("lifetime_kills", 0)) == plays and _state.highest_stage_cleared == 0 and _state.daily_kills == 0, "no cuenta para misiones, récords ni campaña")
	_expect(_state.selected_character_id == chosen and "arma:variante_01" in _state.discovered_evolutions, "vuelve el héroe y la evolución queda en el Códex")
	_drop_world(world)
	_reset_run_state()
	gold = _state.gold
	_state._settle_run(true, 10, tutorial.MAP)
	_expect(_state.gold == gold, "la segunda vez no paga")
	_state.load_data({})
	_reset_run_state()

func _test_arsenal_maldito() -> void:
	const ARSENAL := {"id": &"cursed_arsenal", "type": "dungeon", "index": 4, "name": "ARSENAL MALDITO", "chapter": 103, "daily": true, "loot": "equipment", "gold_reward": 180, "gems_reward": 6, "modifier": "guards"}
	_reset_run_state()
	_state.load_data({"level": 15})
	_expect(_state.is_dungeon_unlocked(4) and not _state.is_dungeon_unlocked(2), "se abre al nivel 15, junto con la primera")
	_state._apply_stage_clear(ARSENAL)
	_expect(_state.dungeons_cleared == 0 and _state.dungeon_level("cursed_arsenal") == 2, "ganarlo sube su nivel sin saltear la cadena de mazmorras")
	_expect(_state.armory_boss_items(1) == 2 and _state.armory_boss_items(6) == 4, "el jefe suelta de 2 a 4 objetos")
	var valid := true
	for dungeon_level in range(1, 7):
		var total := 0
		for weight in _state.armory_weights(dungeon_level).values():
			valid = valid and int(weight) > 0
			total += int(weight)
		valid = valid and total == 100
	_expect(valid, "las rarezas suman 100 en todos los niveles")
	_state.load_data({"level": 15})
	_state.begin_stage(ARSENAL)
	_state.screen = "playing"
	var world := _make_world()
	_expect(world.arena() != null and world._next_elite_time <= 45.0, "arena cerrada y el primer élite al doble de velocidad")
	var enemy: Node2D = world._spawn_enemy_at(Vector2(200, 0), 0, 1)
	world._roll_equipment_loot(enemy)
	_expect(world._loot.size() == 1, "cada élite suelta un objeto")
	enemy.is_boss = true
	world._roll_equipment_loot(enemy)
	enemy.is_boss = false
	_expect(world._loot.size() == 3, "y el jefe, dos en nivel 1")
	_expect(world._loot.all(func(drop): return not EquipmentCatalog.recipe(str(drop["id"])).is_empty()), "todos existen en el catálogo")
	_drop_world(world)
	_state.load_data({})
	_reset_run_state()
	_expect(ResourceLoader.exists(ChapterCatalog.floor_path(103)) and DirAccess.dir_exists_absolute(ChapterCatalog.decor_dir(103)), "tiene suelo y decorados, propios o prestados")

func _test_medidor_de_rendimiento() -> void:
	_expect(int(ProjectSettings.get_setting("application/run/max_fps.mobile", 0)) == 60, "en el teléfono el límite es 60 FPS")
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	_state.screen = "playing"
	var world := _make_world()
	var perf: Node = world.perf
	_expect(perf.report().is_empty(), "sin cuadros medidos no hay informe")
	for i in 99:
		perf.add_frame(10.0, 5, 30.0)
	perf.add_frame(100.0, 42, 65.0)
	var data: Dictionary = perf.report()
	_expect(absf(data["fps"] - 100000.0 / 1090.0) < 0.1, "FPS promedio (%.1f)" % data["fps"])
	_expect(absf(data["low_fps"] - 10.0) < 0.1, "el 1 %% más lento (%.1f)" % data["low_fps"])
	_expect(data["hitches"] == 1 and data["worst_at"] == 65 and data["worst_enemies"] == 42, "ubica el peor cuadro")
	_expect((data["minutes"] as Array).size() == 2 and data["minutes"][1]["enemies"] == 42, "y separa por minuto")
	_state.screen = "paused"
	perf._last_usec = 0
	for i in 3:
		await process_frame
	_expect(perf.report()["frames"] == 100, "en pausa no cuenta")
	# Aparece en la pantalla final, gane o pierda.
	for victory: bool in [true, false]:
		if not victory:
			_drop_world(world)
			_reset_run_state()
			_state.begin_stage(STAGE_ONE)
			world = _make_world()
			world.perf.add_frame(20.0, 3, 1.0)
		_state.screen = "playing"
		world.end_run(victory)
		var screen: Control = (load("res://scripts/ui/RunResultScreen.gd") as GDScript).new()
		screen.setup(victory)
		root.add_child(screen)
		var report := screen.find_child("PerformanceReport", true, false) as Label
		_expect(report != null and report.text.contains("FPS promedio") and report.text.contains("Victoria" if victory else "Derrota"), "el informe está en el resultado")
		_expect(not report.is_visible_in_tree(), "la pantalla abre en el resumen")
		screen._show_tab(1)
		_expect(report.is_visible_in_tree() and screen.find_child("CopyReport", true, false) != null, "y la pestaña lo muestra con su botón de copiar")
		root.remove_child(screen)
		screen.free()
	_drop_world(world)
	_state.last_run_summary = {}
	var empty: Control = (load("res://scripts/ui/RunResultScreen.gd") as GDScript).new()
	root.add_child(empty)
	_expect(_label_texts(empty).has("No hay mediciones de esta partida."), "sin datos lo dice y no falla")
	root.remove_child(empty)
	empty.free()
	_state.load_data({})
	_reset_run_state()

func _test_tope_de_enemigos() -> void:
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	_state.screen = "playing"
	var world := _make_world()
	for i in 200:
		world.spawn_enemy()
	_expect(world.enemies.size() == world.ENEMY_CAP and world.capped_spawns > 0, "los comunes paran en el tope (%d)" % world.enemies.size())
	world.run_wave_event("ring")
	_expect(world.enemies.size() == world.ENEMY_CAP + 16, "la horda igual llega entera")
	for i in 5:
		world.run_wave_event("swarm")
		world.run_wave_event("ring")
	_expect(world.enemies.size() == world.EVENT_ENEMY_CAP, "y los eventos tienen su propio tope")
	world.spawn_elite(1)
	world.run_wave_event("miniboss")
	_expect(world.enemies.size() == world.EVENT_ENEMY_CAP + 2, "élites y mini-jefes entran siempre")
	_drop_world(world)
	_reset_run_state()

func _test_calidad_grafica() -> void:
	var view: GDScript = load("res://scripts/ui/WorldView.gd")
	_expect(_state.graphics_quality == 2 and not view.needed(2), "viene en Alta y dibuja directo")
	_expect(view.render_size(Vector2i(1272, 2772), 0.75) == Vector2i(954, 2079), "Media en el moto g67")
	_expect(view.render_size(Vector2i(720, 1600), 0.5) == Vector2i(480, 1067), "Baja respeta el ancho mínimo")
	_expect(view.render_size(Vector2i(320, 640), 0.5) == Vector2i(320, 640), "nunca dibuja más que la pantalla")
	_state.set_graphics_quality(0)
	_state.set_show_fps(true)
	var payload: Dictionary = _through_json(_state.save_payload())
	_expect(not _state.cloud_profile().has("graphics_quality") and not _state.cloud_profile().has("show_fps"), "es del teléfono: no va a la nube")
	_state.load_data({})
	_expect(_state.graphics_quality == 2 and not _state.show_fps, "un guardado viejo queda en Alta y sin medidor")
	_state.load_data(payload)
	_expect(_state.graphics_quality == 0 and _state.show_fps, "se guardan")
	payload["graphics_quality"] = 99
	_state.load_data(payload)
	_expect(_state.graphics_quality == 2, "un valor dañado se corrige")
	_reset_run_state()
	_state.begin_stage(STAGE_ONE)
	_state.screen = "playing"
	var holder: Control = view.new()
	holder.setup(0)
	root.add_child(holder)
	var world: Node = load("res://scripts/game_world.gd").new()
	holder.viewport.add_child(world)
	_expect(world.get_viewport_rect().size.round() == holder.get_viewport_rect().size.round(), "el combate ve el mismo espacio que en Alta")
	root.remove_child(holder)
	holder.free()
	_state.load_data({})
	_reset_run_state()
