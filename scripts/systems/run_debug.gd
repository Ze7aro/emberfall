extends RefCounted

## Testing aids for a run in progress (the HUD's debug buttons, only in debug
## builds): force events, grow the build and swap abilities.

const GameWorld := preload("res://scripts/game_world.gd")

var world: GameWorld

func _init(game_world: GameWorld) -> void:
	world = game_world

func run(action: String) -> void:
	if not OS.is_debug_build():
		return
	match action:
		"boss":
			if not world.boss_spawned:
				world.spawn_boss()
		"elite":
			world.spawn_elite(1)
		"miniboss":
			world.spawn_elite(2)
		"horde":
			world.run_wave_event("ring" if randf() < 0.5 else "swarm")
		"drops":
			for i in 4:
				world.spawn_pickup(world.player.position + Vector2.from_angle(TAU * i / 4.0) * 90.0, [EmberfallPickup.Kind.POTION, EmberfallPickup.Kind.MAGNET, EmberfallPickup.Kind.BOMB, EmberfallPickup.Kind.GOLD_MAGNET][i])
		"active":
			_grow("active")
		"passive":
			_grow("passive")
		"hero_level":
			world.add_xp(maxi(1, world.XP_PER_LEVEL - world.xp))

## Debug ACTIVA / PASIVA: add the next unowned ability of that kind at level 1;
## with every slot full, level the first one below max, and once all are
## maxed evolve the first active that can.
func _grow(kind: String) -> void:
	var is_active_kind := kind == "active"
	var owned: Dictionary = world.skills if is_active_kind else world.passives
	var slots := AbilityCatalog.ACTIVE_SLOTS if is_active_kind else AbilityCatalog.PASSIVE_SLOTS
	var catalog: Array = AbilityCatalog.ACTIVES.keys() if is_active_kind else AbilityCatalog.PASSIVES.keys()
	var target := ""
	if owned.size() < slots:
		for id: String in catalog:
			if not owned.has(id):
				target = id
				break
	if target.is_empty():
		for id: String in owned:
			var max_level := AbilityCatalog.MAX_LEVEL if is_active_kind else AbilityCatalog.passive_max_level(id)
			if world.ability_level(id) < max_level:
				target = id
				break
	if target.is_empty():
		if is_active_kind:
			for id: String in world.skills:
				if world.can_evolve(id):
					world._apply_evolution(id)
					world._refresh_powers()
					return
		world.announced.emit("PRUEBA: todo al máximo", world.GOLD)
		return
	world._apply_upgrade(target)
	world._refresh_powers()
	world.announced.emit("PRUEBA: %s NV. %d" % [AbilityCatalog.display_name(target), world.ability_level(target)], world.GOLD)

## Debug CAMBIAR: owned abilities of a kind that can be swapped out. Heroes'
## weapons are left out: they are the basic attack.
func swappable(active_kind: bool) -> Array:
	var owned: Dictionary = world.skills if active_kind else world.passives
	return owned.keys().filter(func(id: String) -> bool: return not AbilityCatalog.is_weapon(id))

## Debug CAMBIAR: abilities that can take `old_id`'s place (same kind, unowned).
func swap_candidates(old_id: String) -> Array:
	var is_active_kind := AbilityCatalog.is_active(old_id)
	var catalog: Array = AbilityCatalog.ACTIVES.keys() if is_active_kind else AbilityCatalog.PASSIVES.keys()
	var owned: Dictionary = world.skills if is_active_kind else world.passives
	return catalog.filter(func(id: String) -> bool: return not owned.has(id))

## Debug CAMBIAR: replace `old_id` with `new_id` at level 1, in the same slot.
func swap(old_id: String, new_id: String) -> bool:
	if not OS.is_debug_build():
		return false
	var is_active_kind := AbilityCatalog.is_active(old_id)
	if old_id not in swappable(is_active_kind) or new_id not in swap_candidates(old_id):
		return false
	var owned: Dictionary = world.skills if is_active_kind else world.passives
	_remove_ability(old_id)
	# Rebuild the dict so the new ability keeps the old one's slot.
	var rebuilt := {}
	for id: String in owned:
		rebuilt[new_id if id == old_id else id] = 1 if id == old_id else owned[id]
	if is_active_kind:
		world.skills = rebuilt
	else:
		world.passives = rebuilt
		if new_id == "vitality":
			world.player.max_hp += world.VITALITY_HP
			world.player.heal(world.VITALITY_HP)
	world._refresh_powers()
	world.announced.emit("PRUEBA: %s → %s NV. 1" % [AbilityCatalog.display_name(old_id), AbilityCatalog.display_name(new_id)], world.GOLD)
	return true

## Undoes what owning `id` set up: its evolution, its persistent nodes and,
## for Vitalidad, the max HP it granted. Leaves the dict entry to the caller.
func _remove_ability(id: String) -> void:
	world.skill_timers.erase(id)
	world.evolved.erase(id)
	if id == "vitality":
		world.player.max_hp = maxi(1, world.player.max_hp - world.VITALITY_HP * world.passive_level(id))
		world.player.hp = mini(world.player.hp, world.player.max_hp)
	# queue_free is deferred: drop the references now so _refresh_powers
	# builds fresh nodes this same frame.
	match id:
		"chain":
			world._storm_queue.clear()
		"orbital":
			if is_instance_valid(world._orbital_wave):
				world._orbital_wave.queue_free()
			world._orbital_wave = null
		"fire":
			if is_instance_valid(world._fire_aura):
				world._fire_aura.queue_free()
			world._fire_aura = null
		"blizzard":
			if is_instance_valid(world._perpetual_winter):
				world._perpetual_winter.queue_free()
			world._perpetual_winter = null
		"aegis":
			world.aegis_charges = 0
			if is_instance_valid(world._aegis_bubble):
				world._aegis_bubble.queue_free()
			world._aegis_bubble = null
		"familiar":
			for familiar in world._familiars:
				if is_instance_valid(familiar):
					familiar.queue_free()
			world._familiars.clear()
