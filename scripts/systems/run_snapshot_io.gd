extends RefCounted

## RUN-RESUME: turns a run in progress into plain data and back. The values
## are read through RunSnapshot, which tolerates damaged saves.
##
## What is saved: the hero, every field that decides the next pick or the
## result (XP, build, timers, events, counters, loot), enemies (élites, mini-
## boss and boss included), XP/gold orbs, pickups and lingering pools/zones.
## What is not: shots and telegraphs already in the air (weapon/skill
## projectiles, meteors, flasks, boss runes and zones), decor and effects.
## Dropping them can only cost a few hits, never repeat a kill, a drop or an
## event. Persistent ability nodes (orbit, aura, familiars…) are rebuilt
## from the build by _refresh_powers().

const GameWorld := preload("res://scripts/game_world.gd")

var world: GameWorld

func _init(game_world: GameWorld) -> void:
	world = game_world

## {} once the run ended or was handed back to the menu.
func capture() -> Dictionary:
	if world._run_reported or world._suspended or not is_instance_valid(world.player) or world.player.hp <= 0:
		return {}
	if GameState.screen not in ["playing", "level_up", "paused"]:
		return {}
	var phase := "level_up" if GameState.screen == "level_up" and not world.current_level_up_options.is_empty() else "playing"
	var saved_enemies: Array = []
	for enemy in world.enemies:
		if is_instance_valid(enemy) and not enemy.dead and not enemy.is_queued_for_deletion():
			saved_enemies.append(enemy.to_snapshot())
	# Orbs leave the list only once their value is credited (_on_orb_removed),
	# so every orb still listed is one the profile has not been paid for.
	var saved_orbs: Array = []
	for orb in world.orbs:
		if is_instance_valid(orb):
			saved_orbs.append(orb.to_snapshot())
	var saved_pickups: Array = []
	for pickup in world.pickups:
		if is_instance_valid(pickup) and not pickup.collected and not pickup.is_queued_for_deletion():
			saved_pickups.append(pickup.to_snapshot())
	var saved_zones: Array = []
	for child in world.get_children():
		if (child is EmberfallPoisonPool or child is EmberfallFrostZone) and not child.is_queued_for_deletion():
			saved_zones.append(child.to_snapshot())
	var context := {}
	for key in GameState.current_stage_context:
		var value = GameState.current_stage_context[key]
		context[str(key)] = str(value) if value is StringName else value
	var ring := world.boss_ring()
	return {
		"version": GameState.RUN_SNAPSHOT_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"phase": phase,
		"context": context,
		"hero": {"id": str(GameState.selected_character_id), "texture": GameState.selected_character_texture, "sprite_folder": GameState.selected_character_sprite_folder},
		"report": world._run_report(),
		"loot": world._loot.duplicate(true),
		"world": {
			"elapsed": world.elapsed, "xp": world.xp, "level": world.level, "kills": world.kills, "reward_kills": world.reward_kills(),
			"spawn_clock": world.spawn_clock, "spawn_interval": world.spawn_interval, "next_elite": world._next_elite_time,
			"chests": world._chests_opened, "evolutions": world._evolutions_done, "kills_by_type": world._kills_by_type.duplicate(),
			"frozen": world._frozen_count, "poison_kills": world._poison_kills, "elite_kills": world._elite_kills, "miniboss_kills": world._miniboss_kills,
			"damage_taken": world._damage_taken, "clean_time": world._clean_time, "revives_left": world._revives_left,
			"events_fired": Array(world._events_fired), "skills": world.skills.duplicate(), "passives": world.passives.duplicate(),
			"evolved": Array(world.evolved), "banished": Array(world.banished), "pending_levels": world.pending_levels, "pending_runes": world.pending_runes,
			"rerolls": world.rerolls, "banishes": world.banishes, "skill_timers": world.skill_timers.duplicate(),
			"level_options": Array(world.current_level_up_options), "boss_spawned": world.boss_spawned,
			"aegis_charges": world.aegis_charges, "aegis_clock": world._aegis_clock,
			"cataclysm_clock": world._cataclysm_clock, "empower_clock": world._empower_clock, "empowered": world._empowered,
			"damage_by_source": world.damage_by_source.duplicate(), "gold_collected": world.gold_this_run(),
			"gold_fraction": world._gold_fraction, "hero_shield": world.hero_shield,
			"dungeon_gems": world._dungeon_gems, "dungeon_gems_dropped": world._dungeon_gems_dropped, "gem_drop_fraction": world._gem_drop_fraction,
			"weapon_attacks": world._weapon_attack_counts.duplicate(), "autosave_clock": world._autosave_clock,
			"equip": world._equip.duplicate(), "effects": world._effects.keys(), "upgrades": world._run_upgrades.duplicate(),
			"bonuses": world.run_bonuses.duplicate(),
			"boss_ring": [ring.position.x, ring.position.y] if ring else [],
		},
		"player": world.player.to_snapshot(),
		"enemies": saved_enemies,
		"orbs": saved_orbs,
		"pickups": saved_pickups,
		"zones": saved_zones,
	}

func _valid_skill_id(id: String) -> bool:
	return AbilityCatalog.is_active(id) or (AbilityCatalog.is_weapon(id) and AbilityCatalog.weapon_hero(id) != null)

func _valid_level_option(id: String) -> bool:
	if world.is_rune(id):
		return world.rune_exists(id)
	if AbilityCatalog.is_evolution(id):
		return world.can_evolve(AbilityCatalog.evolution_source(id))
	if AbilityCatalog.is_passive(id):
		return world.passive_level(id) < AbilityCatalog.passive_max_level(id)
	return _valid_skill_id(id) and world.skill_level(id) < world.MAX_ABILITY_LEVEL

## Rebuilds the run from GameState.active_run: base fields first, then the
## build's persistent nodes, then the entities, and only at the end the
## screen (paused, or the same level-up choice) so nothing ticks halfway.
func restore(snapshot: Dictionary) -> void:
	var w := RunSnapshot.dict(snapshot.get("world"))
	world.player.apply_snapshot(RunSnapshot.dict(snapshot.get("player")))
	world.elapsed = maxf(0.0, RunSnapshot.f(w.get("elapsed"), 0.0))
	world.xp = maxi(0, RunSnapshot.i(w.get("xp"), 0))
	world.level = maxi(1, RunSnapshot.i(w.get("level"), 1))
	# Runs saved before XP became a percentage carry their own level length.
	var old_xp := w.has("xp_needed")
	if old_xp:
		world.xp = int(world.XP_PER_LEVEL * float(world.xp) / maxi(1, RunSnapshot.i(w.get("xp_needed"), 1)))
	world.xp = mini(world.xp, world.XP_PER_LEVEL - 1)
	world.kills = maxi(0, RunSnapshot.i(w.get("kills"), 0))
	world._reward_kills = maxi(world.kills, RunSnapshot.i(w.get("reward_kills"), world.kills))
	world.spawn_clock = maxf(0.0, RunSnapshot.f(w.get("spawn_clock"), 0.0))
	world.spawn_interval = clampf(RunSnapshot.f(w.get("spawn_interval"), world.spawn_interval), 0.55, 2.2)
	world._next_elite_time = maxf(world.elapsed, RunSnapshot.f(w.get("next_elite"), world.elapsed + world.ELITE_INTERVAL_MIN))
	world._chests_opened = maxi(0, RunSnapshot.i(w.get("chests"), 0))
	world._evolutions_done = maxi(0, RunSnapshot.i(w.get("evolutions"), 0))
	world._kills_by_type = RunSnapshot.int_map(w.get("kills_by_type"))
	world._frozen_count = maxi(0, RunSnapshot.i(w.get("frozen"), 0))
	world._poison_kills = maxi(0, RunSnapshot.i(w.get("poison_kills"), 0))
	world._elite_kills = maxi(0, RunSnapshot.i(w.get("elite_kills"), 0))
	world._miniboss_kills = maxi(0, RunSnapshot.i(w.get("miniboss_kills"), 0))
	world._damage_taken = maxi(0, RunSnapshot.i(w.get("damage_taken"), 0))
	world._clean_time = clampf(RunSnapshot.f(w.get("clean_time"), 0.0), 0.0, world.elapsed)
	world._revives_left = maxi(0, RunSnapshot.i(w.get("revives_left"), 0))
	world._events_fired.clear()
	for entry in RunSnapshot.list(w.get("events_fired")):
		var index := RunSnapshot.i(entry, -1)
		if index >= 0 and index < world.WAVE_EVENTS.size() and index not in world._events_fired:
			world._events_fired.append(index)
	world._loot = []
	for drop in RunSnapshot.list(snapshot.get("loot")):
		if drop is Dictionary and not EquipmentCatalog.recipe(str(drop.get("id", ""))).is_empty():
			world._loot.append({"id": str(drop["id"]), "rarity": RunSnapshot.s(drop.get("rarity"), "common")})
	world.run_bonuses = {}
	var saved_bonuses := RunSnapshot.float_map(w.get("bonuses"))
	for id: String in saved_bonuses:
		if world.CHEST_BONUSES.has(id) or world.RUNES.has(id):
			world.run_bonuses[id] = maxf(0.0, float(saved_bonuses[id]))
	world.skills = {}
	var saved_skills := RunSnapshot.int_map(w.get("skills"))
	var initial_weapon := world.own_weapon_id()
	if _valid_skill_id(initial_weapon):
		world.skills[initial_weapon] = clampi(int(saved_skills.get(initial_weapon, 1)), 1, world.MAX_ABILITY_LEVEL)
	for id: String in saved_skills:
		if id != initial_weapon and _valid_skill_id(id) and world.skills.size() < AbilityCatalog.ACTIVE_SLOTS:
			world.skills[id] = clampi(int(saved_skills[id]), 1, world.MAX_ABILITY_LEVEL)
	world.passives = {}
	var saved_passives := RunSnapshot.int_map(w.get("passives"))
	for saved_id: String in saved_passives:
		# Celeridad became part of Enfriamiento: an older run keeps its levels.
		var id := "cooldown" if saved_id == "haste" else saved_id
		if AbilityCatalog.is_passive(id) and (world.passives.has(id) or world.passives.size() < AbilityCatalog.PASSIVE_SLOTS):
			world.passives[id] = clampi(world.passive_level(id) + int(saved_passives[saved_id]), 1, AbilityCatalog.passive_max_level(id))
	world.evolved.clear()
	for id in RunSnapshot.strings(w.get("evolved")):
		if world.skills.has(id):
			world.evolved.append(id)
	world.banished.clear()
	world.banished.append_array(RunSnapshot.strings(w.get("banished")))
	world.pending_levels = maxi(0, RunSnapshot.i(w.get("pending_levels"), 0))
	world.pending_runes = maxi(0, RunSnapshot.i(w.get("pending_runes"), 0))
	world.rerolls = maxi(0, RunSnapshot.i(w.get("rerolls"), 0))
	world.banishes = maxi(0, RunSnapshot.i(w.get("banishes"), 0))
	world.skill_timers = {}
	var saved_timers := RunSnapshot.float_map(w.get("skill_timers"))
	for id: String in saved_timers:
		if world.skills.has(id):
			world.skill_timers[id] = maxf(0.0, float(saved_timers[id]))
	world.aegis_charges = clampi(RunSnapshot.i(w.get("aegis_charges"), 0), 0, world.aegis_max_charges())
	world._aegis_clock = maxf(0.0, RunSnapshot.f(w.get("aegis_clock"), 0.0))
	world._cataclysm_clock = maxf(0.0, RunSnapshot.f(w.get("cataclysm_clock"), 0.0))
	world._empower_clock = maxf(0.0, RunSnapshot.f(w.get("empower_clock"), 0.0))
	world._empowered = RunSnapshot.b(w.get("empowered"), false)
	world.damage_by_source = RunSnapshot.int_map(w.get("damage_by_source"))
	world._weapon_attack_counts = RunSnapshot.int_map(w.get("weapon_attacks"))
	world._autosave_clock = clampf(RunSnapshot.f(w.get("autosave_clock"), 0.0), 0.0, world.RUN_AUTOSAVE_INTERVAL)
	# The gold picked up so far is already in the profile; keep "+N ORO"
	# right even if the player spent gold in the menu meanwhile.
	world._gold_at_start = GameState.gold - maxi(0, RunSnapshot.i(w.get("gold_collected"), 0))
	world._dungeon_gems = maxi(0, RunSnapshot.i(w.get("dungeon_gems"), 0))
	world._dungeon_gems_dropped = clampi(RunSnapshot.i(w.get("dungeon_gems_dropped"), 0), world._dungeon_gems, maxi(world._dungeon_gems, world.dungeon_gem_cap()))
	world._gem_drop_fraction = clampf(RunSnapshot.f(w.get("gem_drop_fraction"), 0.0), 0.0, 1.0)
	world._gold_fraction = clampf(RunSnapshot.f(w.get("gold_fraction"), 0.0), 0.0, 1.0)
	world.hero_shield = clampi(RunSnapshot.i(w.get("hero_shield"), 0), 0, world.HERO_SHIELD_MAX)
	world._refresh_powers()
	for entry in RunSnapshot.list(snapshot.get("enemies")):
		if entry is Dictionary:
			_restore_enemy(entry)
	# A boss that was up but is missing from the save comes back instead of
	# leaving a run that can never be won.
	world.boss_spawned = is_instance_valid(world.boss)
	if world.boss_spawned and world._arena != null:
		world._arena.attach_boss(world.boss)
	elif world.boss_spawned:
		# Older saves have no ring: it closes around the hero.
		world._close_ring(RunSnapshot.v2(w.get("boss_ring"), world.player.position))
		world._ring.attach_boss(world.boss, true)
	for entry in RunSnapshot.list(snapshot.get("orbs")):
		if entry is Dictionary:
			_restore_orb(entry, old_xp)
	for entry in RunSnapshot.list(snapshot.get("pickups")):
		if entry is Dictionary:
			var kind := RunSnapshot.i(entry.get("kind"), -1)
			if kind >= 0 and kind < EmberfallPickup.Kind.size():
				world.spawn_pickup(RunSnapshot.v2(entry.get("pos"), world.player.position), kind)
				world.pickups.back().apply_snapshot(entry)
	for entry in RunSnapshot.list(snapshot.get("zones")):
		if entry is Dictionary:
			_restore_zone(entry)
	world.ground.follow(world.player.global_position)
	var options: Array[String] = []
	for id in RunSnapshot.strings(w.get("level_options")):
		if _valid_level_option(id) and id not in world.banished and options.size() < 3:
			options.append(id)
	if str(snapshot.get("phase", "")) == "level_up" or world.pending_levels + world.pending_runes > 0:
		if world.pending_runes == 0:
			world.pending_levels = maxi(1, world.pending_levels)
		# A rune of a chest is only on offer while one is pending, and first.
		if options.is_empty() or options.any(world.is_big_rune) != (world.pending_runes > 0):
			world._present_level_up()
		else:
			world.current_level_up_options = options
			GameState.change_screen("level_up")
	else:
		# Back in the run, but paused: the player resumes with a tap once
		# they have their bearings, same as after a focus loss.
		GameState.change_screen("paused")

func _restore_enemy(data: Dictionary) -> void:
	var as_boss := RunSnapshot.b(data.get("boss"), false)
	if as_boss and is_instance_valid(world.boss):
		return # only one boss per run
	var enemy: EmberfallEnemy
	if as_boss:
		var boss_node := EmberfallBoss.new()
		boss_node.setup(world.player, 1.0, true)
		boss_node.configure_variant(clampi(RunSnapshot.i(data.get("variant"), world._boss_variant_for_chapter()), 0, EmberfallBoss.Variant.size() - 1))
		world._dress_boss(boss_node)
		enemy = boss_node
	else:
		enemy = EmberfallEnemy.new()
		enemy.setup(world.player, 1.0, false, clampi(RunSnapshot.i(data.get("arch"), 0), 0, EmberfallEnemy.Archetype.size() - 1))
		# Stats come from the snapshot; make_elite() would scale them again.
		enemy.elite_tier = clampi(RunSnapshot.i(data.get("elite"), 0), 0, 2)
	enemy.position = RunSnapshot.v2(data.get("pos"), world.player.position + Vector2(540, 0))
	enemy.apply_snapshot(data)
	enemy.game_ref = world
	if world.LIGHTING_ENABLED:
		if as_boss:
			enemy.add_child(world.make_light(220.0, Color(0.55, 0.95, 0.95), 0.7))
		elif enemy.elite_tier > 0:
			enemy.add_child(world.make_light(150.0, Color("e8b84a") if enemy.elite_tier == 1 else Color("b07cff"), 0.6))
	enemy.tree_exiting.connect(world._on_enemy_removed.bind(enemy))
	world.add_child(enemy)
	world.enemies.append(enemy)
	if as_boss:
		world.boss = enemy
		GameState.set_boss_encounter(true)

func _restore_orb(data: Dictionary, old_xp := false) -> void:
	var amount := RunSnapshot.i(data.get("value"), 0)
	if amount <= 0:
		return
	if old_xp and not RunSnapshot.b(data.get("gold"), false):
		# Old gems stored XP points, 10 for a blue one.
		var tier := clampi(RunSnapshot.i(data.get("tier"), 0), 0, 2)
		amount = world.GEM_TIER_VALUE[tier] if tier > 0 else maxi(1, amount / 10)
	var orb := EmberfallXPOrb.new()
	orb.position = RunSnapshot.v2(data.get("pos"), world.player.position)
	orb.setup(amount, RunSnapshot.b(data.get("gold"), false), RunSnapshot.i(data.get("tier"), 0), RunSnapshot.b(data.get("gems"), false))
	orb.magnetized = RunSnapshot.b(data.get("mag"), false)
	orb.tree_exiting.connect(world._on_orb_removed.bind(orb))
	world.add_child(orb)
	world.orbs.append(orb)

func _restore_zone(data: Dictionary) -> void:
	var zone: Node2D
	match str(data.get("kind", "")):
		"pool": zone = preload("res://scripts/components/poison_pool.gd").new()
		"frost": zone = preload("res://scripts/components/frost_zone.gd").new()
		_: return
	zone.position = RunSnapshot.v2(data.get("pos"), world.player.position)
	zone.game_ref = world
	zone.apply_snapshot(data)
	world.add_child(zone)
