extends Node

const TutorialRun := preload("res://scripts/data/tutorial_run.gd")

signal screen_changed(screen: String)
signal energy_changed(value: int)
signal gold_changed(value: int)
signal gems_changed(value: int)
signal essence_changed(value: int)
## Hourglasses owned or time left on the running one (every second while it runs).
signal hourglass_changed
## The daily gift was claimed, or a new day made the next one available.
signal login_changed
## A new day: the free and ad offers can be claimed again.
signal free_offers_changed
signal run_finished(victory: bool)
signal level_changed(value: int)
signal experience_changed(current: int, needed: int)
signal notifications_changed(unread: int)
signal selected_character_changed(character_id: StringName)
signal progress_changed
signal inventory_changed
signal energy_countdown_changed(seconds_left: int)
signal missions_changed
signal boss_encounter_changed(active: bool)
signal music_enabled_changed(value: bool)
signal effects_enabled_changed(value: bool)

const SAVE_PATH := "user://emberfall_save.json"
const MAX_ENERGY := 25
const ENERGY_COST := 5
const ENERGY_INTERVAL := 300.0
## 5 chapters x 3 sub-chapters (ChapterCatalog). Saves keep their stage
## index: stages 1-9 are the same fights they were before the split.
const STAGE_COUNT := ChapterCatalog.STAGE_COUNT
## Dungeons open after the last stage of chapter 3.
## Dungeons open at this account level (GameState.level), not by campaign stage.
const DUNGEON_UNLOCK_LEVEL := 15

## Six equipment slots; items, stats and rarities live in EquipmentCatalog.
const EQUIPMENT_TYPES := EquipmentCatalog.TYPES
const EQUIPMENT_TYPE_LABELS := EquipmentCatalog.TYPE_LABELS
const RARITY_LABELS := EquipmentCatalog.RARITY_LABELS

const DAY_SECONDS := 86400.0
const WEEK_SECONDS := 604800.0

## Missions. `type` is the period counter that tracks progress toward
## `target`: one of the built-in ones (daily_kills, weekly_gold…) or
## "stat:<name>", a generic per-period counter fed by track_mission_stat().
## `tier` (1 easy, 2 medium, 3 hard) decides which slot of the daily rotation
## a mission can fill; `points` are the activity points it adds to the
## period's chest track. "route" is where the card's IR button sends the player.
##
## Every day DAILY_SLOTS missions are drawn from DAILY_POOL (seeded by the
## day's reset time, so the set is stable until the next reset): two easy,
## two medium and one hard, always worth 100 activity points in total.
const DAILY_POOL := [
	{"id": "daily_kills", "period": "daily", "tier": 1, "points": 15, "name": "CACERÍA DIARIA", "description": "Elimina 200 enemigos", "type": "daily_kills", "target": 200, "gold": 30, "gems": 0, "route": "home"},
	{"id": "daily_play", "period": "daily", "tier": 1, "points": 15, "name": "A LAS CRIPTAS", "description": "Juega 3 partidas", "type": "stat:plays", "target": 3, "gold": 25, "gems": 0, "route": "home"},
	{"id": "daily_time", "period": "daily", "tier": 1, "points": 15, "name": "AGUANTE", "description": "Sobrevive 15 minutos en total", "type": "stat:seconds", "target": 900, "unit": "time", "gold": 30, "gems": 0, "route": "home"},
	{"id": "daily_gold", "period": "daily", "tier": 2, "points": 20, "name": "BOTÍN DIARIO", "description": "Consigue 500 de oro", "type": "daily_gold", "target": 500, "gold": 0, "gems": 1, "route": "home"},
	{"id": "daily_level", "period": "daily", "tier": 2, "points": 20, "name": "PODER CRECIENTE", "description": "Llega a nivel 18 en una partida", "type": "stat:best_level", "target": 18, "gold": 45, "gems": 0, "route": "home"},
	{"id": "daily_elites", "period": "daily", "tier": 2, "points": 20, "name": "CAZA MAYOR", "description": "Derrota 6 élites", "type": "stat:elites", "target": 6, "gold": 45, "gems": 0, "route": "home"},
	{"id": "daily_chests", "period": "daily", "tier": 2, "points": 20, "name": "SAQUEO", "description": "Abre 2 cofres", "type": "daily_chests", "target": 2, "gold": 40, "gems": 0, "route": "shop"},
	{"id": "daily_runs", "period": "daily", "tier": 3, "points": 30, "name": "AVENTURA DIARIA", "description": "Supera 2 pantallas o mazmorras", "type": "daily_runs", "target": 2, "gold": 50, "gems": 1, "route": "home"},
	{"id": "daily_slaughter", "period": "daily", "tier": 3, "points": 30, "name": "MATANZA", "description": "Elimina 1000 enemigos", "type": "daily_kills", "target": 1000, "gold": 60, "gems": 1, "route": "home"},
	{"id": "daily_evolve", "period": "daily", "tier": 3, "points": 30, "name": "FORMA FINAL", "description": "Evoluciona 3 habilidades", "type": "stat:evolutions", "target": 3, "gold": 60, "gems": 1, "route": "home"},
]
## How many missions of each tier the daily rotation draws.
const DAILY_SLOTS := {1: 2, 2: 2, 3: 1}

## Weekly missions are fixed (100 activity points in total). Each asks for at
## least seven times what the hardest daily of its kind does.
const WEEKLY_MISSIONS := [
	{"id": "weekly_kills", "period": "weekly", "tier": 1, "points": 10, "name": "EXTERMINIO SEMANAL", "description": "Elimina 7000 enemigos", "type": "weekly_kills", "target": 7000, "gold": 150, "gems": 3, "route": "home"},
	{"id": "weekly_gold", "period": "weekly", "tier": 2, "points": 15, "name": "FORTUNA SEMANAL", "description": "Consigue 4000 de oro", "type": "weekly_gold", "target": 4000, "gold": 0, "gems": 6, "route": "home"},
	{"id": "weekly_elites", "period": "weekly", "tier": 2, "points": 15, "name": "VERDUGO DE ÉLITES", "description": "Derrota 50 élites", "type": "stat:elites", "target": 50, "gold": 120, "gems": 2, "route": "home"},
	{"id": "weekly_chests", "period": "weekly", "tier": 2, "points": 15, "name": "BÓVEDA SEMANAL", "description": "Abre 15 cofres", "type": "weekly_chests", "target": 15, "gold": 0, "gems": 5, "route": "shop"},
	{"id": "weekly_upgrades", "period": "weekly", "tier": 3, "points": 20, "name": "LEGADO", "description": "Compra 8 mejoras permanentes", "type": "stat:upgrades", "target": 8, "gold": 0, "gems": 4, "route": "upgrades"},
	{"id": "weekly_runs", "period": "weekly", "tier": 3, "points": 25, "name": "CAMPAÑA SEMANAL", "description": "Supera 15 pantallas o mazmorras", "type": "weekly_runs", "target": 15, "gold": 300, "gems": 8, "route": "dungeons"},
]

var screen := "menu"
var energy := MAX_ENERGY
var energy_timestamp := Time.get_unix_time_from_system()
var gold := 0
var gems := 0
## Material for upgrading equipment (from salvaging items).
var essence := 0
var high_score := 0
var permanent_damage := 0
var permanent_health := 0
var permanent_speed := 0
## Every other permanent upgrade (UpgradeCatalog), id -> level.
var permanent_upgrades: Dictionary = {}
## Lifetime stats that unlock abilities (AbilityCatalog.UNLOCKS).
var run_stats: Dictionary = {"lifetime_kills": 0, "bosses_defeated": 0, "best_level": 0, "chests_opened": 0, "evolutions_done": 0, "best_time": 0}
var unlocked_abilities: Array[String] = []
## Stats per hero, only from runs played with that hero (see
## AbilityCatalog.WEAPON_CHALLENGES), and the weapons already unlocked.
var hero_stats: Dictionary = {}
var unlocked_weapons: Array[String] = []
var music_enabled := true
var effects_enabled := true
## Volume of the music and of every sound effect (SFX and UI buses), 0..1.
## The switches above still mute; these set how loud it is when on.
var music_volume := 1.0
var effects_volume := 1.0
var tutorial_completed := false
## Accessibility/comfort options (Configuración).
var vibration_enabled := true
## Turns off camera shake, hit stop and bright hit flashes.
var reduce_motion := false
## Stats list on the left of the HUD during a run (Configuración).
var show_run_stats := true
## FPS counter in the corner during a run (Configuración).
var show_fps := false
## 0 low, 1 medium, 2 high: pixels the combat is drawn with (WorldView.gd).
## Applies to the next run.
const GRAPHICS_HIGH := 2
var graphics_quality := GRAPHICS_HIGH
## 0 small, 1 normal, 2 large — see JOYSTICK_SCALES.
var joystick_size := 1
## "auto" (idioma del dispositivo), "es" o "en" — ver Localization.
var language := "auto"
const JOYSTICK_SCALES := [0.8, 1.0, 1.3]
var boss_encounter_active := false

var level := 1
var experience := 0
var experience_to_next := 100
var selected_character_id: StringName = &"variante_01"
var selected_character_texture := ""
var selected_character_sprite_folder := ""
var selected_map_id: StringName = &""
var notifications: Array = []

# Progression
var highest_stage_cleared := 0
var dungeons_cleared := 0
## "type_index" keys (e.g. "stage_3", "dungeon_1") already cleared at least
## once — drives the one-time first-clear bonus in finish_run().
var first_clears: Array = []
const FIRST_CLEAR_BONUS_GOLD := 40
const FIRST_CLEAR_GEMS := 85
var owned_characters: Array = [&"variante_01"]
var equipment_inventory: Array = []
## Persistent counter for item uids (see _generate_item_uid) — never derived
## from a clock or from engine uptime, so it can't collide across sessions.
var _next_item_uid := 0
## Global loadout, independent of which hero is active: one item per
## equipment type (weapon/armor/helmet/amulet/ring/boots).
var equipped_by_type: Dictionary = {"weapon": "", "armor": "", "helmet": "", "amulet": "", "ring": "", "boots": ""}

# Daily/weekly mission counters. Each resets to 0 (and un-claims its
# missions) once its period elapses; see _check_period_resets().
var daily_reset_at := Time.get_unix_time_from_system()
var weekly_reset_at := Time.get_unix_time_from_system()
var daily_kills := 0
var daily_gold := 0
var daily_runs := 0
var daily_chests := 0
var weekly_kills := 0
var weekly_gold := 0
var weekly_runs := 0
var weekly_chests := 0
var claimed_daily_missions: Array = []
var claimed_weekly_missions: Array = []
## Generic mission counters ("stat:<name>" mission types), per period.
var mission_stats := {"daily": {}, "weekly": {}}

# Context for the run currently starting/in progress, and the last one used
# (kept after the run ends so the result screen can offer "retry").
var current_stage_context: Dictionary = {}
var last_stage_context: Dictionary = {}
## Filled when a run ends (game_world.end_run + finish_run) for the result
## screen. Not saved: it only describes the run that just finished.
var last_run_summary: Dictionary = {}
var last_run_rewards: Dictionary = {}

# AUD-11: whether any persisted field changed since the last save() without
# being flushed yet — set by mid-run mutations like add_gold() so they don't
# get lost to a crash or force-close before the next natural save point.
var _save_dirty := false
var _last_dirty_save_at := 0.0
const DIRTY_SAVE_INTERVAL := 5.0

# RUN-RESUME: one run per profile can be left mid-way and continued later.
# `active_run` is that run's snapshot (plain JSON data, never nodes; see
# game_world.capture_snapshot()). It lives inside the same save file as the
# profile, so gold already credited by the run and the snapshot of the orbs
# still on the floor are always written together — a resumed run can never
# hand out the same pickup twice.
const RUN_SNAPSHOT_VERSION := 1
const RUN_SNAPSHOT_PHASES := ["playing", "level_up"]
var active_run: Dictionary = {}
## Set by the live game_world: every save() during a run refreshes the
## snapshot first, so profile and run never drift apart on disk.
var _run_snapshot_provider := Callable()
## While > 0, save() only marks the profile dirty; end_save_batch() writes it
## once. Ending a run uses it so stats, rewards, loot and the cleared
## snapshot land in one atomic write (no premio doble ni run fantasma).
var _save_batch_depth := 0

func _ready() -> void:
	load_save()
	refresh_energy()
	_tick_hourglass()
	_check_period_resets()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_energy_tick)
	add_child(timer)

func _on_energy_tick() -> void:
	refresh_energy()
	energy_countdown_changed.emit(seconds_until_next_energy())
	_tick_hourglass()
	_check_period_resets()
	# AUD-11: gold picked up mid-run only lives in memory until something else
	# triggers a save (finish_run, buying, etc.) — a force-close or crash
	# mid-run would silently lose it. Flush it to disk on a short throttle
	# instead of on every pickup, so a mid-run save spike doesn't hammer disk I/O.
	# It goes to another thread: a normal save() is a visible hitch in combat.
	_collect_background_save()
	if _save_dirty:
		var now := Time.get_unix_time_from_system()
		if _background_save_queued or absf(now - _last_dirty_save_at) >= DIRTY_SAVE_INTERVAL:
			save_in_background()
			_last_dirty_save_at = now

## Resets daily/weekly mission counters (and un-claims their missions) once
## their period has fully elapsed since the last reset.
## GameClock goes back when it had run ahead and the real time arrives. What
## was claimed ahead stays claimed until that day really comes; more than a
## day ahead can't come from GameClock (an old save made with a wrong date),
## so that is the longest wait.
func _check_period_resets() -> void:
	var now := GameClock.now()
	var today := GameClock.today()
	hourglass_ad_at = minf(hourglass_ad_at, now + DAY_SECONDS)
	login_last_day = mini(login_last_day, today + 1)
	for id in dungeon_entry_day:
		dungeon_entry_day[id] = mini(int(dungeon_entry_day[id]), today + 1)
	free_offers_day = mini(free_offers_day, today + 1)
	if free_offers_day < today:
		free_offers_day = today
		if not claimed_free_offers.is_empty():
			claimed_free_offers = []
			free_offers_changed.emit()
			_autosave()
	if can_claim_login() != _login_was_claimable:
		_login_was_claimable = not _login_was_claimable
		login_changed.emit()
	daily_reset_at = minf(daily_reset_at, now + DAY_SECONDS)
	if now - daily_reset_at >= DAY_SECONDS:
		daily_reset_at = now
		daily_kills = 0; daily_gold = 0; daily_runs = 0; daily_chests = 0
		claimed_daily_missions = []
		claimed_daily_milestones = []
		mission_stats["daily"] = {}
		_daily_cache_seed = -1
		missions_changed.emit()
		_autosave()
	weekly_reset_at = minf(weekly_reset_at, now + DAY_SECONDS)
	if now - weekly_reset_at >= WEEK_SECONDS:
		weekly_reset_at = now
		weekly_kills = 0; weekly_gold = 0; weekly_runs = 0; weekly_chests = 0
		claimed_weekly_missions = []
		claimed_weekly_milestones = []
		mission_stats["weekly"] = {}
		missions_changed.emit()
		_autosave()

func seconds_until_daily_reset() -> int:
	return maxi(0, int(DAY_SECONDS - (GameClock.now() - daily_reset_at)))

func seconds_until_weekly_reset() -> int:
	return maxi(0, int(WEEK_SECONDS - (GameClock.now() - weekly_reset_at)))

func seconds_until_next_energy() -> int:
	if energy >= MAX_ENERGY:
		return 0
	var elapsed := GameClock.now() - energy_timestamp
	if elapsed < 0.0: # Energy recovered ahead of time, see refresh_energy().
		return int(ceil(ENERGY_INTERVAL - elapsed))
	var remaining := ENERGY_INTERVAL - fmod(elapsed, ENERGY_INTERVAL)
	return int(ceil(remaining))

func change_screen(value: String) -> void:
	# AUD-11: leaving "playing" (pause, victory, defeat) is exactly when the OS
	# is likeliest to suspend or kill the app (focus loss, phone call) — flush
	# any gold collected this run before that can happen instead of waiting
	# for the next throttled tick.
	# RUN-RESUME: pausing (or opening a level-up) also stores the run snapshot.
	# In the background, so neither hitches: MainLayout does its own save()
	# when the app really is being suspended or closed.
	var leaving_playing := screen == "playing" and value != "playing"
	screen = value
	screen_changed.emit(value)
	if leaving_playing and (_save_dirty or _run_snapshot_provider.is_valid()):
		save_in_background()
		_last_dirty_save_at = Time.get_unix_time_from_system()

func can_start() -> bool:
	refresh_energy()
	return energy >= ENERGY_COST

func start_run() -> bool:
	if TutorialRun.is_tutorial(current_stage_context):
		save() # free
		return true
	refresh_energy()
	if energy < ENERGY_COST:
		return false
	var was_full := energy >= MAX_ENERGY
	energy -= ENERGY_COST
	energy_changed.emit(energy)
	# A daily dungeon's entry is spent the moment the run starts (saved
	# below), so quitting or losing doesn't give the day's entry back.
	if is_daily_dungeon(current_stage_context):
		dungeon_entry_day[str(current_stage_context.get("id", ""))] = GameClock.today()
		progress_changed.emit()
	# Spending doesn't reset the regen countdown unless it wasn't running yet
	# (i.e. energy was full, so there was nothing counting down until now).
	if was_full:
		var now := GameClock.now()
		energy_timestamp = clampf(energy_timestamp, now, now + MAX_ENERGY * ENERGY_INTERVAL)
	save()
	return true

func select_map(map_id: StringName) -> void:
	selected_map_id = map_id
	save()

## Domain-side gate on top of whatever the screen's own buttons already
## disable — a stage/dungeon must actually be unlocked to be startable, not
## just "not clickable in this particular UI".
func is_scenario_unlocked(context: Dictionary) -> bool:
	var index_value = context.get("index", 0)
	var index := int(index_value) if index_value is int or index_value is float else 0
	match str(context.get("type", "")):
		"stage": return is_stage_unlocked(index)
		HeroicCatalog.TYPE: return is_heroic_unlocked(index)
		"dungeon": return is_dungeon_unlocked(index)
		"tutorial": return true
	return false

func begin_stage(context: Dictionary) -> bool:
	if not is_scenario_unlocked(context):
		return false
	return_hero()
	if TutorialRun.is_tutorial(context):
		_borrow_tutorial_hero()
	if is_daily_dungeon(context):
		if not can_enter_dungeon_today(str(context.get("id", ""))):
			return false
		# The run plays at the level the dungeon had when it started.
		context = context.duplicate()
		context["dungeon_level"] = dungeon_level(str(context.get("id", "")))
	current_stage_context = context
	last_stage_context = context
	select_map(StringName(str(context.get("id", ""))))
	return true

## The tutorial is always played with the first hero. The player's own choice
## waits here (and is what gets saved) until the menu is back.
var _hero_waiting := {}

func _borrow_tutorial_hero() -> void:
	_hero_waiting = {"id": selected_character_id, "texture": selected_character_texture, "folder": selected_character_sprite_folder}
	var hero := get_character_data(TutorialRun.HERO)
	selected_character_id = TutorialRun.HERO
	selected_character_texture = hero.texture_path
	selected_character_sprite_folder = hero.sprite_folder
	selected_character_changed.emit(selected_character_id)

## Gives the player's hero back after the tutorial.
func return_hero() -> void:
	if _hero_waiting.is_empty():
		return
	selected_character_id = _hero_waiting["id"]
	selected_character_texture = _hero_waiting["texture"]
	selected_character_sprite_folder = _hero_waiting["folder"]
	_hero_waiting = {}
	selected_character_changed.emit(selected_character_id)

func has_won_tutorial() -> bool:
	return first_clears.has("tutorial_0")

## Gems picked up mid-run (a daily gem dungeon's loot).
func add_gems(amount: int) -> void:
	if amount <= 0:
		return
	gems += amount
	_save_dirty = true
	gems_changed.emit(gems)

## Rewards granted immediately as loot is collected mid-run (gold/xp orbs).
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	daily_gold += amount
	weekly_gold += amount
	_save_dirty = true
	gold_changed.emit(gold)
	missions_changed.emit()

func finish_run(victory: bool, kills: int) -> void:
	if screen != "playing":
		return
	_settle_run(victory, kills, current_stage_context)
	SfxPlayer.play("progression/victory.wav" if victory else "progression/player_defeat.wav", false)
	change_screen("victory" if victory else "defeat")
	run_finished.emit(victory)
	missions_changed.emit()
	current_stage_context = {}
	return_hero()
	save()

## End-of-run rewards (kills, victory bonus, first clear, XP). Shared by
## finish_run() and forfeit_pending_run(); callers save.
func _settle_run(victory: bool, kills: int, context: Dictionary) -> void:
	last_run_rewards = {"gold": 0, "gems": 0, "xp": 0, "first_clear": false, "essence": 0, "items": []}
	if TutorialRun.is_tutorial(context):
		# Free to play, so it pays once and counts for nothing else.
		if victory and not has_won_tutorial():
			first_clears.append("tutorial_0")
			last_run_rewards["first_clear"] = true
			last_run_rewards["gold"] = FIRST_CLEAR_BONUS_GOLD
			last_run_rewards["gems"] = FIRST_CLEAR_GEMS
			gold += FIRST_CLEAR_BONUS_GOLD
			gems += FIRST_CLEAR_GEMS
			gold_changed.emit(gold)
			gems_changed.emit(gems)
		return
	high_score = maxi(high_score, kills)
	daily_kills += kills
	weekly_kills += kills
	if victory:
		var bonus_gold := int(context.get("gold_reward", 20 + kills / 2))
		var bonus_gems := int(context.get("gems_reward", 0))
		# ECON-02: the very first clear of a given stage/dungeon pays extra —
		# repeating it for farming still pays the normal reward, just not
		# this one-time bonus, so replaying stays worthwhile without making
		# grinding a specific stage the best strategy.
		var clear_key := "%s_%s" % [str(context.get("type", "stage")), str(context.get("index", 0))]
		var is_dungeon := str(context.get("type", "stage")) == "dungeon"
		var is_heroic := HeroicCatalog.is_heroic(context)
		if is_heroic:
			bonus_gold = HeroicCatalog.gold_for_win(bonus_gold)
		if not first_clears.has(clear_key):
			first_clears.append(clear_key)
			bonus_gold += HeroicCatalog.FIRST_GOLD if is_heroic else FIRST_CLEAR_BONUS_GOLD
			bonus_gems = HeroicCatalog.FIRST_GEMS if is_heroic else FIRST_CLEAR_GEMS
			last_run_rewards["first_clear"] = true
			if is_heroic:
				last_run_rewards["essence"] = HeroicCatalog.FIRST_ESSENCE
				add_essence(HeroicCatalog.FIRST_ESSENCE)
				var chapter := ChapterCatalog.chapter_of_stage(int(context.get("index", 1)))
				if heroic_cleared_in(chapter) == ChapterCatalog.SUBCHAPTERS:
					var prize := roll_loot("heroic_chapter", EquipmentCatalog.set_for_chapter(chapter))
					last_run_rewards["items"] = [_grant_item(str(prize["rarity"]), str(prize["id"]))]
					inventory_changed.emit()
			# First clear of a dungeon: an epic item or better.
			if is_dungeon:
				var drop := roll_loot("dungeon_first")
				last_run_rewards["items"] = [_grant_item(str(drop["rarity"]), str(drop["id"]))]
				inventory_changed.emit()
		elif is_dungeon:
			var gained := DUNGEON_REPEAT_ESSENCE + DUNGEON_REPEAT_ESSENCE_STEP * int(context.get("index", 1))
			last_run_rewards["essence"] = gained
			add_essence(gained)
		elif is_heroic:
			last_run_rewards["essence"] = HeroicCatalog.REPEAT_ESSENCE
			add_essence(HeroicCatalog.REPEAT_ESSENCE)
		last_run_rewards["gold"] = bonus_gold
		last_run_rewards["gems"] = bonus_gems
		gold += bonus_gold
		daily_gold += bonus_gold
		weekly_gold += bonus_gold
		gems += bonus_gems
		daily_runs += 1
		weekly_runs += 1
		gold_changed.emit(gold)
		gems_changed.emit(gems)
		_apply_stage_clear(context)
	var xp_gain: int = (30 + kills) if victory else (10 + kills / 2)
	last_run_rewards["xp"] = xp_gain
	add_experience(xp_gain)

# --- Run snapshot (RUN-RESUME) -------------------------------------------------

func has_resumable_run() -> bool:
	return not active_run.is_empty()

## Short facts for the menu's "REANUDAR" card: {name, time, level, hero}.
func resumable_run_summary() -> Dictionary:
	if active_run.is_empty():
		return {}
	var context: Dictionary = active_run.get("context", {})
	var world: Dictionary = active_run.get("world", {})
	return {
		"name": _safe_string(context.get("name"), ""),
		"type": _safe_string(context.get("type"), "stage"),
		"time": maxi(0, int(_safe_float(world.get("elapsed"), 0.0))),
		"level": maxi(1, _safe_int(world.get("level"), 1)),
		"hero": _safe_string(active_run.get("hero", {}).get("id"), ""),
	}

## Stores a snapshot built by game_world (validated first) and saves.
func save_run_snapshot(snapshot: Dictionary) -> bool:
	if not is_valid_run_snapshot(snapshot):
		return false
	active_run = snapshot
	save()
	return true

## Drops the pending run. `persist` false leaves the write to the caller
## (end_run batches it with the rewards).
func clear_run_snapshot(persist: bool = true) -> void:
	active_run = {}
	_save_dirty = true
	if persist:
		save()

func set_run_snapshot_provider(provider: Callable) -> void:
	_run_snapshot_provider = provider

func clear_run_snapshot_provider(provider: Callable = Callable()) -> void:
	if not provider.is_valid() or _run_snapshot_provider == provider:
		_run_snapshot_provider = Callable()

func begin_save_batch() -> void:
	_save_batch_depth += 1

func end_save_batch() -> void:
	_save_batch_depth = maxi(0, _save_batch_depth - 1)
	if _save_batch_depth == 0 and _save_dirty:
		save()

## Restores the run's own context (scenario and hero) without touching
## energy or begin_stage(): a resumed run was already paid for. Returns the
## snapshot to hand to game_world, or {} if it no longer validates (then it
## is discarded so the menu goes back to normal).
func prepare_resume() -> Dictionary:
	if active_run.is_empty():
		return {}
	if not is_valid_run_snapshot(active_run):
		push_warning("Emberfall: la partida guardada no es válida y se descarta")
		clear_run_snapshot()
		return {}
	var context: Dictionary = active_run["context"]
	current_stage_context = context.duplicate(true)
	last_stage_context = context.duplicate(true)
	return_hero()
	if TutorialRun.is_tutorial(context):
		_borrow_tutorial_hero()
		return active_run
	var hero: Dictionary = active_run["hero"]
	selected_character_id = StringName(str(hero["id"]))
	selected_character_texture = _safe_string(hero.get("texture"), selected_character_texture)
	selected_character_sprite_folder = _safe_string(hero.get("sprite_folder"), selected_character_sprite_folder)
	selected_character_changed.emit(selected_character_id)
	return active_run

## Abandoning a saved run from the menu counts as the defeat it would have
## been in-run (game_world.end_run(false)): lifetime stats, loot and defeat
## XP, exactly once, in a single write together with the cleared snapshot.
## Returns the rewards granted ({} when there was nothing to abandon).
func forfeit_pending_run() -> Dictionary:
	if active_run.is_empty():
		return {}
	var snapshot := active_run
	active_run = {}
	if not is_valid_run_snapshot(snapshot) or TutorialRun.is_tutorial(snapshot["context"]):
		save()
		return {}
	var report: Dictionary = snapshot.get("report", {}) if snapshot.get("report", {}) is Dictionary else {}
	var stats := report.duplicate(true)
	stats["victory"] = false
	var kills := maxi(0, _safe_int(stats.get("kills"), 0))
	var loot_value = snapshot.get("loot", [])
	var loot: Array = (loot_value as Array).filter(func(drop): return drop is Dictionary and EquipmentCatalog.recipe(str(drop.get("id", ""))) != {}) if loot_value is Array else []
	begin_save_batch()
	record_run(stats)
	var items := grant_run_loot(loot)
	_settle_run(false, kills, snapshot["context"])
	last_run_rewards["items"] = items
	missions_changed.emit()
	_save_dirty = true
	end_save_batch()
	return last_run_rewards

## Structural check for a stored/incoming snapshot: right version and phase,
## a scenario the profile can still play and a hero it owns. Field-level
## values are clamped again by game_world when restoring.
func is_valid_run_snapshot(snapshot: Variant) -> bool:
	if not snapshot is Dictionary or (snapshot as Dictionary).is_empty():
		return false
	var data: Dictionary = snapshot
	if _safe_int(data.get("version"), -1) != RUN_SNAPSHOT_VERSION:
		return false
	if not _safe_string(data.get("phase"), "") in RUN_SNAPSHOT_PHASES:
		return false
	var context = data.get("context")
	if not context is Dictionary or not str(context.get("type", "")) in ["stage", HeroicCatalog.TYPE, "dungeon", "tutorial"]:
		return false
	if not is_scenario_unlocked(context):
		return false
	var hero = data.get("hero")
	if not hero is Dictionary or not (hero.get("id") is String) or not owns_character(StringName(str(hero["id"]))):
		return false
	var world = data.get("world")
	var player = data.get("player")
	if not world is Dictionary or not player is Dictionary:
		return false
	var elapsed := _safe_float(world.get("elapsed"), -1.0)
	if elapsed < 0.0 or is_nan(elapsed) or is_inf(elapsed):
		return false
	if _safe_int(player.get("hp"), 0) <= 0 or _safe_int(player.get("max_hp"), 0) <= 0:
		return false
	for key in ["enemies", "orbs", "pickups", "zones"]:
		if data.has(key) and not data[key] is Array:
			return false
	return true

func _apply_stage_clear(context: Dictionary) -> void:
	var type := str(context.get("type", "stage"))
	var index := int(context.get("index", 0))
	if type == "stage":
		if index > highest_stage_cleared:
			highest_stage_cleared = index
			if index % ChapterCatalog.SUBCHAPTERS == 0:
				add_notification("Campaña heroica: se abrió el capítulo %d" % ChapterCatalog.chapter_of_stage(index))
			progress_changed.emit()
			missions_changed.emit()
	elif type == HeroicCatalog.TYPE:
		progress_changed.emit() # the clear itself is in first_clears
	elif type == "dungeon":
		# The equipment dungeon is apart from the 1-2-3 chain.
		if index > dungeons_cleared and index != ARMORY_INDEX:
			dungeons_cleared = index
			progress_changed.emit()
			missions_changed.emit()
		if is_daily_dungeon(context):
			var id := str(context.get("id", ""))
			dungeon_levels[id] = mini(DUNGEON_MAX_LEVEL, dungeon_level(id) + 1)
			progress_changed.emit()

func is_stage_unlocked(index: int) -> bool:
	return index <= 1 or highest_stage_cleared >= index - 1

func is_stage_cleared(index: int) -> bool:
	return index >= 1 and highest_stage_cleared >= index

## -- Heroic campaign (HeroicCatalog) --
## Its progress is its first clears ("heroic_N"), apart from the normal one. A
## chapter opens once it is beaten in normal; inside it, stages go in order.

## Which campaign Inicio shows. Not saved: every session starts on the normal.
var showing_heroic := false

func is_heroic_open() -> bool:
	return is_stage_cleared(ChapterCatalog.SUBCHAPTERS)

func is_heroic_cleared(index: int) -> bool:
	return first_clears.has("%s_%d" % [HeroicCatalog.TYPE, index])

func is_heroic_unlocked(index: int) -> bool:
	if index < 1 or index > STAGE_COUNT or not is_stage_cleared(ChapterCatalog.chapter_of_stage(index) * ChapterCatalog.SUBCHAPTERS):
		return false
	return ChapterCatalog.subchapter_of_stage(index) == 1 or is_heroic_cleared(index - 1)

func heroic_cleared_in(chapter: int) -> int:
	var count := 0
	for sub in ChapterCatalog.SUBCHAPTERS:
		count += int(is_heroic_cleared((chapter - 1) * ChapterCatalog.SUBCHAPTERS + sub + 1))
	return count

func heroic_cleared_count() -> int:
	var count := 0
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		count += heroic_cleared_in(chapter)
	return count

## The first open one still to beat; with none, the last one beaten.
func current_heroic_stage() -> int:
	var last := 1
	for index in range(1, STAGE_COUNT + 1):
		if is_heroic_cleared(index):
			last = index
		elif is_heroic_unlocked(index):
			return index
	return last

## Index (1-based) of the furthest stage the player can play: Inicio opens on it.
func last_unlocked_stage() -> int:
	return clampi(highest_stage_cleared + 1, 1, STAGE_COUNT)

func are_dungeons_unlocked() -> bool:
	return level >= DUNGEON_UNLOCK_LEVEL

func is_dungeon_unlocked(index: int) -> bool:
	return are_dungeons_unlocked() and (index <= 1 or index == ARMORY_INDEX or dungeons_cleared >= index - 1)

func add_experience(amount: int) -> void:
	if amount <= 0:
		return
	experience += amount
	var dungeons_were_open := are_dungeons_unlocked()
	while experience >= experience_to_next:
		experience -= experience_to_next
		experience_to_next = int(experience_to_next * 1.25)
		level += 1
		level_changed.emit(level)
	experience_changed.emit(experience, experience_to_next)
	if not dungeons_were_open and are_dungeons_unlocked():
		progress_changed.emit()
		add_notification("¡Mazmorras desbloqueadas!")
	save()

func set_selected_character(character_id: StringName, texture_path: String = "", sprite_folder: String = "") -> void:
	if not owns_character(character_id):
		return
	selected_character_id = character_id
	selected_character_texture = texture_path
	selected_character_sprite_folder = sprite_folder
	selected_character_changed.emit(character_id)
	save()

func owns_character(character_id: StringName) -> bool:
	return owned_characters.has(character_id)

var _character_data_cache: Dictionary = {}

## Loads (and caches) the CharacterData resource for a hero id, so gameplay
## code can read per-hero fields (attack_name, attack_color, ...) without
## duplicating the roster that CharacterEquipmentScreen already maintains.
func get_character_data(character_id: StringName) -> CharacterData:
	if _character_data_cache.has(character_id):
		return _character_data_cache[character_id]
	if _character_data_cache.is_empty():
		for data in CharacterCatalog.load_all():
			_character_data_cache[StringName(str(data.id))] = data
	return _character_data_cache.get(character_id)

## Cost, currency and unlock requirement all come from the hero's own
## CharacterData — never from the caller — so a purchase can't be forged by
## passing a different cost than the one actually listed, and the unlock
## requirement is enforced here too, not just by a disabled button in the UI.
func character_requirement_met(requirement: String) -> bool:
	if requirement == "":
		return true
	if requirement.begins_with("stage_"):
		return highest_stage_cleared >= int(requirement.trim_prefix("stage_"))
	if requirement.begins_with("dungeon_"):
		return dungeons_cleared >= int(requirement.trim_prefix("dungeon_"))
	return true

func buy_character(character_id: StringName) -> bool:
	if owns_character(character_id):
		return false
	var data := get_character_data(character_id)
	if data == null or not character_requirement_met(data.requirement):
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	if data.currency == "gems":
		if gems < data.cost:
			SfxPlayer.play("economy/purchase_failed.wav", false)
			return false
		gems -= data.cost
		gems_changed.emit(gems)
	else:
		if gold < data.cost:
			SfxPlayer.play("economy/purchase_failed.wav", false)
			return false
		gold -= data.cost
		gold_changed.emit(gold)
	owned_characters.append(character_id)
	save()
	SfxPlayer.play("economy/purchase_success.wav", false)
	return true

func unread_notification_count() -> int:
	var count := 0
	for entry in notifications:
		if not bool(entry.get("read", false)):
			count += 1
	return count

func add_notification(text: String) -> void:
	notifications.push_front({"text": text, "read": false, "timestamp": Time.get_unix_time_from_system()})
	notifications = notifications.slice(0, 30)
	notifications_changed.emit(unread_notification_count())
	SfxPlayer.play_ui("ui/notification.wav")
	save()

func mark_notifications_read() -> void:
	for entry in notifications:
		entry["read"] = true
	notifications_changed.emit(0)
	save()

func set_music_enabled(value: bool) -> void:
	music_enabled = value
	music_enabled_changed.emit(value)
	save()

## Not persisted — a boss is only ever "active" mid-run, and every run starts
## with it false (see game_world.gd). Just lets MusicDirector (and anything
## else) know when to switch to boss music without reaching into game_world.
func set_boss_encounter(active: bool) -> void:
	if boss_encounter_active == active:
		return
	boss_encounter_active = active
	boss_encounter_changed.emit(active)

## Slider value; `persist` false while dragging (saved when it's released).
func set_music_volume(value: float, persist := true) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply_audio_volumes()
	if persist:
		save()

func set_effects_volume(value: float, persist := true) -> void:
	effects_volume = clampf(value, 0.0, 1.0)
	apply_audio_volumes()
	if persist:
		save()

## Bus volumes from the sliders: 0 mutes the bus outright.
func apply_audio_volumes() -> void:
	for pair in [["Music", music_volume], ["SFX", effects_volume], ["UI", effects_volume]]:
		var bus := AudioServer.get_bus_index(str(pair[0]))
		if bus < 0:
			continue
		var volume: float = pair[1]
		AudioServer.set_bus_mute(bus, volume <= 0.001)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))

func set_effects_enabled(value: bool) -> void:
	effects_enabled = value
	effects_enabled_changed.emit(value)
	save()

func set_vibration_enabled(value: bool) -> void:
	vibration_enabled = value
	save()

func set_reduce_motion(value: bool) -> void:
	reduce_motion = value
	save()

func set_show_run_stats(value: bool) -> void:
	show_run_stats = value
	save()

func set_show_fps(value: bool) -> void:
	show_fps = value
	save()

func set_graphics_quality(value: int) -> void:
	graphics_quality = clampi(value, 0, GRAPHICS_HIGH)
	save()

func set_language(value: String) -> void:
	language = value
	save()

func set_joystick_size(value: int) -> void:
	joystick_size = clampi(value, 0, JOYSTICK_SCALES.size() - 1)
	save()

func joystick_scale() -> float:
	return float(JOYSTICK_SCALES[clampi(joystick_size, 0, JOYSTICK_SCALES.size() - 1)])

## Short buzz on phones, respecting the Vibración option.
func vibrate(ms: int) -> void:
	if vibration_enabled:
		Input.vibrate_handheld(ms)

func mark_tutorial_completed() -> void:
	if tutorial_completed:
		return
	tutorial_completed = true
	save()

## AUD-08: the shop's product/energy/chest catalogues used to live only in
## ShopScreen.gd, which meant GameState just trusted whatever amount/cost a
## caller passed it — a UI bug (or a hand-edited call) could buy any amount
## for any price. These are now the single source of truth; ShopScreen reads
## them for display and buys by index, never by raw amount/cost.
## "usd" marks a real-money offer, sold by the Monetization autoload: it
## cannot be bought with gems (cost -1) and buy_*_offer() refuses it.
## "ad_first" additionally gives it once a day for a rewarded ad.
const COIN_OFFERS := [
	{"id": "recarga_oro_gratis", "amount": 100, "cost": 0, "art": "COINS"},
	{"id": "recarga_oro_baja", "amount": 500, "cost": -1, "usd": "0,99", "ad_first": true, "art": "STACK"},
	{"id": "recarga_oro_media", "amount": 1200, "cost": -1, "usd": "1,99", "art": "PILE"},
	{"id": "bolsa_oro_media", "amount": 3200, "cost": -1, "usd": "4,99", "art": "BAG"},
	{"id": "cofre_oro_medio", "amount": 7000, "cost": -1, "usd": "9,99", "art": "CHEST"},
	{"id": "cofre_oro_grande", "amount": 15000, "cost": -1, "usd": "19,99", "art": "CHEST"},
]
const ENERGY_OFFERS := [
	{"id": "recarga_energia_gratuita", "amount": 20, "cost": 0, "art": "ENERGY"},
	{"id": "recarga_energia_media", "amount": 60, "cost": -1, "usd": "0,99", "ad_first": true, "art": "BOTTLE"},
	{"id": "recarga_energia_grande", "amount": 150, "cost": -1, "usd": "1,99", "art": "BOTTLES"},
]
const ESSENCE_OFFERS := [
	{"id": "recarga_esencia_baja", "amount": 200, "cost": -1, "usd": "0,99", "art": "ESSENCE"},
	{"id": "recarga_esencia_media", "amount": 500, "cost": -1, "usd": "1,99", "art": "ESSENCE"},
	{"id": "recarga_esencia_grande", "amount": 1500, "cost": -1, "usd": "4,99", "art": "ESSENCE"},
]
const GEM_OFFERS := [
	{"id": "recarga_gemas_baja", "amount": 80, "cost": -1, "usd": "0,99", "art": "GEMS"},
	{"id": "recarga_gemas_media", "amount": 170, "cost": -1, "usd": "1,99", "art": "GEMS"},
	{"id": "bolsa_gemas_media", "amount": 450, "cost": -1, "usd": "4,99", "art": "GEMS"},
	{"id": "cofre_gemas_medio", "amount": 950, "cost": -1, "usd": "9,99", "art": "GEMS"},
	{"id": "cofre_gemas_grande", "amount": 2000, "cost": -1, "usd": "19,99", "art": "GEMS"},
]
## Every catalogue that may hold real-money offers, by delivery kind.
const STORE_OFFERS := {"gems": GEM_OFFERS, "coin": COIN_OFFERS, "energy": ENERGY_OFFERS, "essence": ESSENCE_OFFERS}
## Haste rune packs (still "hourglass" in code), bought with gems. The single
## one is not here: it is free for an ad, and sold for HOURGLASS_GEM_COST gems
## while that ad waits.
const HOURGLASS_OFFERS := [
	{"id": "reloj_arena_3", "amount": 3, "cost": 80, "art": "x3"},
	{"id": "reloj_arena_5", "amount": 5, "cost": 125, "art": "x5"},
]
## Buying this many chests at once takes CHEST_BULK_DISCOUNT % off.
const CHEST_BULK := 10
const CHEST_BULK_DISCOUNT := 10
const CHEST_TIERS := [
	{"id": "baul_comun", "title": "BAÚL COMÚN", "cost": 150, "rarities": ["COMÚN", "POCO COMÚN"], "art": "COMMON",
		"weights": {"common": 65, "uncommon": 35}},
	{"id": "baul_epico", "title": "BAÚL ÉPICO", "cost": 400, "rarities": ["RARO", "ÉPICO"], "art": "EPIC",
		"weights": {"rare": 72, "epic": 28}},
]
## Offers already claimed today: the "GRATIS" ones ("coin_<index>",
## "energy_<index>") and those paid with an ad (ad_offer_key()). Emptied when
## the day changes, see _check_period_resets().
var claimed_free_offers: Array = []
## Day (GameClock.today()) those claims belong to.
var free_offers_day := -1

func _is_free_offer_available(key: String) -> bool:
	return not claimed_free_offers.has(key)

func _mark_free_offer_claimed(key: String) -> void:
	if not claimed_free_offers.has(key):
		claimed_free_offers.append(key)

## Store-facing gem/gold purchases, resolved entirely from the catalogues
## above by index — never from caller-supplied amount/cost.
func buy_coin_offer(index: int) -> bool:
	if index < 0 or index >= COIN_OFFERS.size():
		return false
	var offer: Dictionary = COIN_OFFERS[index]
	if offer.has("usd"):
		return false
	var cost := int(offer.cost)
	var key := "coin_%d" % index
	if cost == 0:
		if not _is_free_offer_available(key):
			SfxPlayer.play("economy/purchase_failed.wav", false)
			return false
		_mark_free_offer_claimed(key)
	elif gems < cost:
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	else:
		gems -= cost
		gems_changed.emit(gems)
	gold += int(offer.amount)
	gold_changed.emit(gold)
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return true

func buy_energy_offer(index: int) -> bool:
	if index < 0 or index >= ENERGY_OFFERS.size():
		return false
	if energy >= MAX_ENERGY:
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	var offer: Dictionary = ENERGY_OFFERS[index]
	if offer.has("usd"):
		return false
	var cost := int(offer.cost)
	var key := "energy_%d" % index
	if cost == 0:
		if not _is_free_offer_available(key):
			SfxPlayer.play("economy/purchase_failed.wav", false)
			return false
		_mark_free_offer_claimed(key)
	elif gems < cost:
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	else:
		gems -= cost
		gems_changed.emit(gems)
	energy = mini(MAX_ENERGY, energy + int(offer.amount))
	energy_changed.emit(energy)
	energy_countdown_changed.emit(seconds_until_next_energy())
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return true

## -- Real-money and rewarded-ad offers (driven by the Monetization autoload) --

## Bought/ad-granted energy may exceed MAX_ENERGY (a paid refill must never be
## lost to the cap); it just stops regenerating until it drops below it.
const ENERGY_OVERFLOW_CAP := 999
## Purchase tokens already granted, so a purchase the store re-delivers
## (app closed before it was consumed) is never paid out twice.
const PROCESSED_PURCHASES_KEPT := 200
var processed_purchases: Array = []
## token -> offer id of those purchases: when one progress replaces another
## (cloud save), what was paid for in the discarded one is delivered again.
var purchase_log: Dictionary = {}

## {"kind": a STORE_OFFERS key, "index": int, "offer": Dictionary}, or {} when
## `offer_id` isn't a real-money offer.
func find_store_offer(offer_id: String) -> Dictionary:
	for kind in STORE_OFFERS:
		var offers: Array = STORE_OFFERS[kind]
		for i in offers.size():
			if str(offers[i].get("id", "")) == offer_id and offers[i].has("usd"):
				return {"kind": kind, "index": i, "offer": offers[i]}
	return {}

## Product ids to register in the store console: one per real-money offer.
func store_offer_ids() -> Array[String]:
	var ids: Array[String] = []
	for kind in STORE_OFFERS:
		for offer in STORE_OFFERS[kind]:
			if offer.has("usd"):
				ids.append(str(offer.id))
	return ids

## Key in claimed_free_offers marking an offer's "watch an ad" claim of the day.
func ad_offer_key(kind: String, index: int) -> String:
	return "ad_%s_%d" % [kind, index]

## Whether today's claim of this offer through a rewarded ad is still there.
func is_ad_offer_pending(offer_id: String) -> bool:
	var found := find_store_offer(offer_id)
	if found.is_empty() or not bool(found.offer.get("ad_first", false)):
		return false
	return not claimed_free_offers.has(ad_offer_key(str(found.kind), int(found.index)))

## Hands over `found.offer.amount` of `found.kind`: store offers, ads and the
## daily gift. Callers save.
func _deliver_store_offer(found: Dictionary) -> void:
	var amount := int(found.offer.get("amount", 0))
	match str(found.kind):
		"coin":
			gold += amount
			gold_changed.emit(gold)
		"essence":
			add_essence(amount)
		"gems":
			gems += amount
			gems_changed.emit(gems)
		"hourglass":
			hourglasses += amount
			hourglass_changed.emit()
		"energy":
			energy = mini(ENERGY_OVERFLOW_CAP, energy + amount)
			energy_changed.emit(energy)
			energy_countdown_changed.emit(seconds_until_next_energy())
	SfxPlayer.play("economy/purchase_success.wav", false)

## Tokens delivered in this session whose save failed: not safe to consume yet.
var _unsaved_purchases := {}

## Delivers a paid offer. `purchase_token` identifies the store purchase: the
## same token is granted only once. True only when the delivery is already on
## disk, which is what makes it safe to consume the purchase in the store.
## False for unknown offers and failed saves; calling again with the same
## token retries the save without delivering twice.
func grant_store_offer(offer_id: String, purchase_token: String) -> bool:
	var found := find_store_offer(offer_id)
	if found.is_empty():
		return false
	if purchase_token != "":
		if processed_purchases.has(purchase_token):
			if _unsaved_purchases.has(purchase_token) and save():
				_unsaved_purchases.erase(purchase_token)
			return not _unsaved_purchases.has(purchase_token)
		_record_purchase(purchase_token, offer_id)
	_deliver_store_offer(found)
	if save():
		return true
	if purchase_token != "":
		_unsaved_purchases[purchase_token] = true
	return false

func _record_purchase(token: String, offer_id: String) -> void:
	processed_purchases.append(token)
	purchase_log[token] = offer_id
	while processed_purchases.size() > PROCESSED_PURCHASES_KEPT:
		purchase_log.erase(processed_purchases.pop_front())

## Delivers the purchases of another progress that this one doesn't have.
## Callers save.
func absorb_purchases(log: Variant) -> void:
	if not log is Dictionary:
		return
	for token in log:
		var found := find_store_offer(str(log[token]))
		if str(token) == "" or found.is_empty() or processed_purchases.has(str(token)):
			continue
		_record_purchase(str(token), str(log[token]))
		_deliver_store_offer(found)

## Delivers an "ad first" offer after its rewarded ad was watched (once), or
## the free hourglass (once every HOURGLASS_AD_SECONDS).
func grant_ad_offer(offer_id: String) -> bool:
	if offer_id == HOURGLASS_AD_ID:
		if hourglass_ad_seconds_left() > 0:
			return false
		hourglass_ad_at = GameClock.now()
		_deliver_store_offer({"kind": "hourglass", "offer": {"amount": 1}})
		save()
		return true
	if not is_ad_offer_pending(offer_id):
		return false
	var found := find_store_offer(offer_id)
	_mark_free_offer_claimed(ad_offer_key(str(found.kind), int(found.index)))
	_deliver_store_offer(found)
	save()
	return true

## Gems for `count` chests of a tier; CHEST_BULK or more get the discount.
func chest_price(tier_index: int, count := 1) -> int:
	var price := int(CHEST_TIERS[tier_index].cost) * count
	return price * (100 - CHEST_BULK_DISCOUNT) / 100 if count >= CHEST_BULK else price

## Opens `count` chests at once, all or nothing. Returns the items, or []
## when they couldn't be bought.
func open_chests_with_gems(tier_index: int, count := 1) -> Array:
	if tier_index < 0 or tier_index >= CHEST_TIERS.size() or count < 1:
		return []
	var price := chest_price(tier_index, count)
	if gems < price:
		return []
	gems -= price; gems_changed.emit(gems)
	var items: Array = []
	for i in count:
		items.append(_grant_item(_roll_rarity(CHEST_TIERS[tier_index].weights)))
	inventory_changed.emit(); daily_chests += count; weekly_chests += count; missions_changed.emit(); save()
	return items

## -- Hourglass: campaign runs go twice as fast for 20 minutes of real time --

const HOURGLASS_SPEED := 2.0
const HOURGLASS_SECONDS := 1200
var hourglasses := 0
## Unix time when the running hourglass ends; 0 when none is running.
var hourglass_ends_at := 0.0
## Last time the running one was checked, to notice the clock going back.
var _hourglass_seen_at := 0.0

func hourglass_seconds_left() -> int:
	if hourglass_ends_at <= 0.0:
		return 0
	return maxi(0, int(ceil(hourglass_ends_at - GameClock.now())))

## The same, for the current run: dungeons are never sped up.
func run_boost_seconds_left() -> int:
	return 0 if str(current_stage_context.get("type", "")) in ["dungeon", "tutorial"] else hourglass_seconds_left()

## One free hourglass for a rewarded ad, every two days.
const HOURGLASS_AD_ID := "reloj_arena_anuncio"
const HOURGLASS_AD_SECONDS := 2.0 * DAY_SECONDS
## Unix time of the last one; 0 when there hasn't been any.
var hourglass_ad_at := 0.0

func hourglass_ad_seconds_left() -> int:
	if hourglass_ad_at <= 0.0:
		return 0
	return maxi(0, int(ceil(hourglass_ad_at + HOURGLASS_AD_SECONDS - GameClock.now())))

## The single rune costs this many gems, but only once the free one was
## taken: while it can be had for an ad, it is not sold.
const HOURGLASS_GEM_COST := 30

func buy_hourglass_with_gems() -> bool:
	if hourglass_ad_seconds_left() <= 0 or gems < HOURGLASS_GEM_COST:
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	gems -= HOURGLASS_GEM_COST
	gems_changed.emit(gems)
	hourglasses += 1
	hourglass_changed.emit()
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return true

## -- Daily gift: seven in a row, then the week starts again --

## One per day. Skipping a day doesn't lose the place in the week.
const LOGIN_REWARDS := [
	{"kind": "hourglass", "amount": 1},
	{"kind": "coin", "amount": 200},
	{"kind": "energy", "amount": 10},
	{"kind": "essence", "amount": 50},
	{"kind": "coin", "amount": 400},
	{"kind": "gems", "amount": 15},
	{"kind": "gems", "amount": 40},
]
## Gifts claimed ever; the place in the week is this modulo 7.
var login_claims := 0
## Day (GameClock.today()) of the last claim, -1 for never.
var login_last_day := -1
var _login_was_claimable := false

func can_claim_login() -> bool:
	return GameClock.today() > login_last_day

## Gifts already claimed in the week on screen: right after the seventh, the
## finished week stays until the next day.
func login_claimed_this_week() -> int:
	var claimed := login_claims % LOGIN_REWARDS.size()
	return LOGIN_REWARDS.size() if claimed == 0 and login_claims > 0 and not can_claim_login() else claimed

## Today's gift, or {} when it was already claimed.
func claim_login() -> Dictionary:
	if not can_claim_login():
		return {}
	var reward: Dictionary = LOGIN_REWARDS[login_claims % LOGIN_REWARDS.size()]
	login_claims += 1
	login_last_day = GameClock.today()
	_login_was_claimable = false
	_deliver_store_offer({"kind": reward.kind, "offer": reward})
	save()
	login_changed.emit()
	return reward

func buy_hourglass_offer(index: int) -> bool:
	if index < 0 or index >= HOURGLASS_OFFERS.size():
		return false
	var offer: Dictionary = HOURGLASS_OFFERS[index]
	if gems < int(offer.cost):
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	gems -= int(offer.cost)
	gems_changed.emit(gems)
	hourglasses += int(offer.amount)
	hourglass_changed.emit()
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return true

## Starts an hourglass, or adds its time to the one already running. Only
## from the menus: never in the middle of a run.
func use_hourglass() -> bool:
	if hourglasses <= 0 or screen in ["playing", "paused", "level_up"]:
		return false
	var now := GameClock.now()
	hourglasses -= 1
	hourglass_ends_at = maxf(now, hourglass_ends_at) + HOURGLASS_SECONDS
	_hourglass_seen_at = now
	hourglass_changed.emit()
	save()
	return true

## Every second. The clock going back doesn't give time back: the end
## moves back with it.
func _tick_hourglass() -> void:
	if hourglass_ends_at <= 0.0:
		return
	var now := GameClock.now()
	if now < _hourglass_seen_at:
		hourglass_ends_at -= _hourglass_seen_at - now
	_hourglass_seen_at = now
	if hourglass_seconds_left() <= 0:
		hourglass_ends_at = 0.0
		_save_dirty = true
	hourglass_changed.emit()

func buy_upgrade(kind: String) -> bool:
	if not UpgradeCatalog.has(kind):
		return false
	var level_value := get_upgrade_level(kind)
	var cost := UpgradeCatalog.cost(kind, level_value)
	if level_value >= UpgradeCatalog.max_level(kind) or gold < cost or not is_upgrade_unlocked(kind):
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	gold -= cost
	set_upgrade_level(kind, level_value + 1)
	track_mission_stat("upgrades", 1)
	gold_changed.emit(gold)
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return true

## Upgrades `kind` hangs from in the tree still without a level.
func missing_upgrades_for(kind: String) -> Array[String]:
	return UpgradeCatalog.above(kind).filter(func(other): return get_upgrade_level(other) <= 0)

## One already owned stays open: saves from before the tree may have levels
## further down than it would allow now.
func is_upgrade_unlocked(kind: String) -> bool:
	return get_upgrade_level(kind) > 0 or missing_upgrades_for(kind).is_empty()

func get_upgrade_level(kind: String) -> int:
	match kind:
		"damage": return permanent_damage
		"health": return permanent_health
		"speed": return permanent_speed
	return int(permanent_upgrades.get(kind, 0))

func set_upgrade_level(kind: String, value: int) -> void:
	match kind:
		"damage": permanent_damage = clampi(value, 0, 10)
		"health": permanent_health = clampi(value, 0, UpgradeCatalog.max_level("health"))
		"speed": permanent_speed = clampi(value, 0, 10)
		_:
			if UpgradeCatalog.has(kind):
				permanent_upgrades[kind] = clampi(value, 0, UpgradeCatalog.max_level(kind))

## -- Ability unlocks --

func is_ability_unlocked(id: String) -> bool:
	return not AbilityCatalog.UNLOCKS.has(id) or id in unlocked_abilities

## Progress toward an unlock as [current, target].
func unlock_progress(id: String) -> Array:
	var requirement: Dictionary = AbilityCatalog.UNLOCKS.get(id, {})
	if requirement.is_empty():
		return [1, 1]
	return [int(run_stats.get(str(requirement["stat"]), 0)), int(requirement["target"])]

## -- Hero weapons --

func is_weapon_unlocked(id: String) -> bool:
	return id in unlocked_weapons

## Progress of a hero's weapon challenge as [current, target].
func weapon_challenge_progress(hero_id: String) -> Array:
	var challenge := AbilityCatalog.weapon_challenge(hero_id)
	if challenge.is_empty():
		return [0, 1]
	var stats: Dictionary = hero_stats.get(hero_id, {})
	return [int(stats.get(str(challenge["stat"]), 0)), int(challenge["target"])]

## Adds a run to its hero's stats and unlocks that hero's weapon when the
## challenge is met. Returns the newly unlocked weapon ids.
func _record_hero_run(stats: Dictionary) -> Array[String]:
	var unlocked: Array[String] = []
	var hero_id := str(stats.get("hero", ""))
	if hero_id == "":
		return unlocked
	var mine: Dictionary = hero_stats.get(hero_id, {})
	var run := {
		"kills": int(stats.get("kills", 0)),
		"bosses": 1 if stats.get("victory", false) else 0,
		"elites": int(stats.get("elites", 0)),
		"frozen": int(stats.get("frozen", 0)),
		"poison_kills": int(stats.get("poison_kills", 0)),
		"evolutions": int(stats.get("evolutions", 0)),
		"best_time": int(stats.get("time", 0)),
		"best_level": int(stats.get("level", 0)),
		"best_clean_time": int(stats.get("clean_time", 0)),
	}
	for key: String in run:
		if key.begins_with("best_"):
			mine[key] = maxi(int(mine.get(key, 0)), int(run[key]))
		else:
			mine[key] = int(mine.get(key, 0)) + int(run[key])
	hero_stats[hero_id] = mine
	var weapon := AbilityCatalog.weapon_id(StringName(hero_id))
	var progress := weapon_challenge_progress(hero_id)
	if weapon not in unlocked_weapons and not AbilityCatalog.weapon_challenge(hero_id).is_empty() and int(progress[0]) >= int(progress[1]):
		unlocked_weapons.append(weapon)
		unlocked.append(weapon)
		var hero := AbilityCatalog.weapon_hero(weapon)
		add_notification("Arma desbloqueada: %s" % (hero.attack_name if hero != null else weapon))
	return unlocked

## -- Códex --
## Abilities/passives ever taken, evolutions ever made, and lifetime kills
## per bestiary key (see BestiaryCatalog). Updated once per run in record_run.
var discovered_abilities: Array[String] = []
var discovered_evolutions: Array[String] = []
var bestiary: Dictionary = {}

func _load_ability_ids(stored: Variant, target: Array[String]) -> void:
	target.clear()
	if not stored is Array:
		return
	for id in stored:
		if id is String and (AbilityCatalog.ACTIVES.has(id) or AbilityCatalog.PASSIVES.has(id) or AbilityCatalog.is_weapon(id)) and id not in target:
			target.append(id)

func _record_discoveries(stats: Dictionary) -> void:
	for id in stats.get("abilities", []):
		if str(id) not in discovered_abilities:
			discovered_abilities.append(str(id))
	for id in stats.get("evolved", []):
		if str(id) not in discovered_evolutions:
			discovered_evolutions.append(str(id))
	var kills_by_type: Dictionary = stats.get("kills_by_type", {})
	for key in kills_by_type:
		bestiary[str(key)] = int(bestiary.get(str(key), 0)) + int(kills_by_type[key])

## The still-locked ability closest to unlocking, as {id, text, current,
## target}; empty once everything is unlocked.
func next_unlock_goal() -> Dictionary:
	var best := {}
	var best_ratio := -1.0
	for id in AbilityCatalog.UNLOCKS:
		if is_ability_unlocked(id):
			continue
		var progress := unlock_progress(id)
		var ratio := float(progress[0]) / maxf(1.0, float(progress[1]))
		if ratio > best_ratio:
			best_ratio = ratio
			best = {"id": id, "text": str(AbilityCatalog.UNLOCKS[id]["text"]), "current": int(progress[0]), "target": int(progress[1])}
	return best

## Called by game_world when a run ends (any way). Adds the run to the
## lifetime stats and unlocks any ability whose goal was reached; returns
## the newly unlocked ids.
func record_run(stats: Dictionary) -> Array[String]:
	if TutorialRun.is_tutorial(current_stage_context):
		_record_discoveries(stats)
		return []
	run_stats["lifetime_kills"] = int(run_stats.get("lifetime_kills", 0)) + int(stats.get("kills", 0))
	run_stats["bosses_defeated"] = int(run_stats.get("bosses_defeated", 0)) + (1 if stats.get("victory", false) else 0)
	run_stats["chests_opened"] = int(run_stats.get("chests_opened", 0)) + int(stats.get("chests", 0))
	run_stats["evolutions_done"] = int(run_stats.get("evolutions_done", 0)) + int(stats.get("evolutions", 0))
	run_stats["best_level"] = maxi(int(run_stats.get("best_level", 0)), int(stats.get("level", 0)))
	run_stats["best_time"] = maxi(int(run_stats.get("best_time", 0)), int(stats.get("time", 0)))
	track_mission_stat("plays", 1)
	track_mission_stat("seconds", int(stats.get("time", 0)))
	track_mission_stat("elites", int(stats.get("elites", 0)))
	track_mission_stat("evolutions", int(stats.get("evolutions", 0)))
	track_mission_stat("best_level", int(stats.get("level", 0)), true)
	_record_discoveries(stats)
	var unlocked: Array[String] = []
	for id in AbilityCatalog.UNLOCKS:
		if id in unlocked_abilities:
			continue
		var progress := unlock_progress(id)
		if int(progress[0]) >= int(progress[1]):
			unlocked_abilities.append(id)
			unlocked.append(id)
			add_notification("Habilidad desbloqueada: %s" % AbilityCatalog.display_name(id))
	unlocked.append_array(_record_hero_run(stats))
	save()
	return unlocked

## -- Equipment / chests --

## Where equipment comes from (besides the shop chests): chance to drop and
## rarity weights. "dungeon_first" is the first clear of a dungeon,
## "heroic_chapter" finishing a chapter of the heroic campaign,
## "weekly_milestone" the last weekly mission milestone.
const LOOT_TABLES := {
	"elite": {"chance": 0.25, "weights": {"common": 70, "uncommon": 30}},
	"miniboss": {"chance": 0.6, "weights": {"uncommon": 60, "rare": 40}},
	"boss": {"chance": 1.0, "weights": {"rare": 75, "epic": 22, "epic_plus": 3}},
	"dungeon_first": {"chance": 1.0, "weights": {"epic": 85, "epic_plus": 12, "legendary": 3}},
	"heroic_chapter": {"chance": 1.0, "weights": {"epic": 85, "epic_plus": 12, "legendary": 3}},
	"weekly_milestone": {"chance": 1.0, "weights": {"rare": 60, "epic": 40}},
}
## -- Daily dungeons: one entry a day each; every win raises its level --

## Dungeons whose map data has "daily": true are played once per local day
## and climb from level 1 to DUNGEON_MAX_LEVEL, one level per victory. Each
## level adds DUNGEON_LOOT_STEP to their loot and DUNGEON_DIFFICULTY_STEP
## to enemy health and damage.
const DUNGEON_MAX_LEVEL := 6
const DUNGEON_LOOT_STEP := 0.25
const DUNGEON_DIFFICULTY_STEP := 0.20
## Dungeon id -> level (1..DUNGEON_MAX_LEVEL); missing means 1.
var dungeon_levels := {}
## Dungeon id -> day (GameClock.today()) its entry was last spent.
var dungeon_entry_day := {}

static func is_daily_dungeon(context: Dictionary) -> bool:
	return str(context.get("type", "")) == "dungeon" and bool(context.get("daily", false))

func dungeon_level(id: String) -> int:
	return clampi(int(dungeon_levels.get(id, 1)), 1, DUNGEON_MAX_LEVEL)

func can_enter_dungeon_today(id: String) -> bool:
	return int(dungeon_entry_day.get(id, -1)) < GameClock.today()

static func dungeon_loot_multiplier(dungeon_level_value: int) -> float:
	return 1.0 + DUNGEON_LOOT_STEP * (clampi(dungeon_level_value, 1, DUNGEON_MAX_LEVEL) - 1)

static func dungeon_difficulty_multiplier(dungeon_level_value: int) -> float:
	return 1.0 + DUNGEON_DIFFICULTY_STEP * (clampi(dungeon_level_value, 1, DUNGEON_MAX_LEVEL) - 1)

## Esencia for clearing a dungeon again: base + per dungeon index.
const DUNGEON_REPEAT_ESSENCE := 30
const DUNGEON_REPEAT_ESSENCE_STEP := 15

## The equipment dungeon (Arsenal Maldito): open with the first daily one.
const ARMORY_INDEX := 4
## Rarity weights at level 1, and what each level adds.
const ARMORY_WEIGHTS := {"uncommon": 60, "rare": 35, "epic": 5}
const ARMORY_WEIGHT_STEP := {"uncommon": -8, "rare": 4, "epic": 4}

## One more item from the boss every two levels: 2, 2, 3, 3, 4, 4.
static func armory_boss_items(dungeon_level_value: int) -> int:
	return 2 + (clampi(dungeon_level_value, 1, DUNGEON_MAX_LEVEL) - 1) / 2

static func armory_weights(dungeon_level_value: int) -> Dictionary:
	var weights := {}
	for rarity: String in ARMORY_WEIGHTS:
		weights[rarity] = int(ARMORY_WEIGHTS[rarity]) + int(ARMORY_WEIGHT_STEP[rarity]) * (clampi(dungeon_level_value, 1, DUNGEON_MAX_LEVEL) - 1)
	return weights

func roll_armory_item(dungeon_level_value: int) -> Dictionary:
	return {"id": EquipmentCatalog.random_recipe(), "rarity": _roll_rarity(armory_weights(dungeon_level_value))}

## A rarity picked by `weights` ({rarity: weight}).
func _roll_rarity(weights: Dictionary) -> String:
	var total := 0
	for r in weights:
		total += int(weights[r])
	var roll := randi() % maxi(1, total)
	for r in weights:
		roll -= int(weights[r])
		if roll < 0:
			return str(r)
	return str(weights.keys()[0])

## {id, rarity} rolled from LOOT_TABLES[source], or {} when nothing drops.
## With a `set_id`, the item is a piece of that set (drops in a chapter).
func roll_loot(source: String, set_id := "", extra_chance := 0.0) -> Dictionary:
	var table: Dictionary = LOOT_TABLES.get(source, {})
	if table.is_empty() or randf() >= float(table.get("chance", 0.0)) + extra_chance:
		return {}
	return {"id": EquipmentCatalog.random_set_piece(set_id), "rarity": _roll_rarity(table["weights"])}

## A new level-1 item in the backpack (callers emit and save).
func _grant_item(rarity: String, recipe_id := "") -> Dictionary:
	if recipe_id == "":
		recipe_id = EquipmentCatalog.random_recipe()
	var item := EquipmentCatalog.make_item(recipe_id, _generate_item_uid(recipe_id), rarity)
	equipment_inventory.append(item)
	return item

## Adds the run's drops ([{id, rarity}]) to the backpack; returns the items.
## finish_run() saves right after.
func grant_run_loot(loot: Array) -> Array:
	var items: Array = []
	for drop in loot:
		items.append(_grant_item(str(drop.get("rarity", "common")), str(drop.get("id", ""))))
	if not items.is_empty():
		inventory_changed.emit()
	return items

## Time.get_ticks_msec() resets to 0 every launch, so two chests opened at
## roughly the same point in two different sessions could mint the exact
## same uid — an incrementing counter that's part of the save can't repeat.
func _generate_item_uid(base_id: String) -> String:
	_next_item_uid += 1
	return "%s_%d" % [base_id, _next_item_uid]

## Upgrading an item costs gold and Esencia (EquipmentCatalog.upgrade_cost);
## salvaging one gives Esencia back. Salvaging replaces the old automatic
## gold refund for duplicates: every drop goes to the backpack and the player
## decides what to keep.
func find_item(uid: String) -> Dictionary:
	for item in equipment_inventory:
		if str(item.get("uid", "")) == uid:
			return item
	return {}

func add_essence(amount: int) -> void:
	if amount <= 0:
		return
	essence += amount
	essence_changed.emit(essence)
	_save_dirty = true

func can_upgrade_item(uid: String) -> bool:
	var item := find_item(uid)
	if item.is_empty():
		return false
	var cost := EquipmentCatalog.upgrade_cost(item)
	return not cost.is_empty() and gold >= int(cost["gold"]) and essence >= int(cost["essence"])

func upgrade_item(uid: String) -> bool:
	if not can_upgrade_item(uid):
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return false
	var item := find_item(uid)
	var cost := EquipmentCatalog.upgrade_cost(item)
	gold -= int(cost["gold"])
	essence -= int(cost["essence"])
	item["level"] = int(item.get("level", 1)) + 1
	gold_changed.emit(gold)
	essence_changed.emit(essence)
	inventory_changed.emit()
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return true

## -- Forge: 3 identical items (same recipe and rarity) fuse into one of the
## next rarity; 2 for Épico+ -> Legendario. The copy with the highest level
## is kept and raised; the Esencia spent on the others is given back.

## Every copy of `uid`'s item with its rarity, highest level first (the
## equipped one first on a tie).
func merge_copies(uid: String) -> Array:
	var item := find_item(uid)
	if item.is_empty():
		return []
	var copies: Array = equipment_inventory.filter(func(other):
		return str(other.get("id", "")) == str(item.get("id", "")) and str(other.get("rarity", "")) == str(item.get("rarity", "")))
	copies.sort_custom(func(a, b):
		var la := int(a.get("level", 1))
		var lb := int(b.get("level", 1))
		if la != lb:
			return la > lb
		return _is_equipped(a) and not _is_equipped(b))
	return copies

## [kept item, materials...] for fusing `uid`'s item, or [] when there are
## not enough copies or the rarity is already the highest.
func merge_selection(uid: String) -> Array:
	var copies := merge_copies(uid)
	if copies.is_empty():
		return []
	var need := EquipmentCatalog.merge_count(str(copies[0].get("rarity", "")))
	if need <= 0 or copies.size() < need:
		return []
	# Keep the best copy; spend the lowest-level ones.
	return [copies[0]] + copies.slice(copies.size() - (need - 1))

func _is_equipped(item: Dictionary) -> bool:
	return str(equipped_by_type.get(str(item.get("equipment_type", "")), "")) == str(item.get("uid", ""))

func _merge(selection: Array) -> Dictionary:
	var kept: Dictionary = selection[0]
	var equipment_type := str(kept.get("equipment_type", ""))
	var refund := 0
	var was_equipped := _is_equipped(kept)
	for material in selection.slice(1):
		refund += EquipmentCatalog.essence_spent(material)
		was_equipped = was_equipped or _is_equipped(material)
		equipment_inventory.erase(material)
	EquipmentCatalog.raise_rarity(kept)
	if was_equipped:
		equipped_by_type[equipment_type] = str(kept.get("uid", ""))
	essence += refund
	return kept

## Fuses `uid`'s item; returns the raised item, or {} when it can't.
func merge_item(uid: String) -> Dictionary:
	var selection := merge_selection(uid)
	if selection.is_empty():
		SfxPlayer.play("economy/purchase_failed.wav", false)
		return {}
	var result := _merge(selection)
	essence_changed.emit(essence)
	inventory_changed.emit()
	SfxPlayer.play("economy/purchase_success.wav", false)
	save()
	return result

## Fuses everything that can be fused, lowest rarity first (so fresh
## results can fuse again). Returns how many fusions were made.
func merge_all() -> int:
	var count := 0
	while true:
		var selection: Array = []
		for rarity in EquipmentCatalog.RARITIES:
			for item in equipment_inventory:
				if str(item.get("rarity", "")) == rarity:
					selection = merge_selection(str(item.get("uid", "")))
					if not selection.is_empty():
						break
			if not selection.is_empty():
				break
		if selection.is_empty():
			break
		_merge(selection)
		count += 1
	if count > 0:
		essence_changed.emit(essence)
		inventory_changed.emit()
		SfxPlayer.play("economy/purchase_success.wav", false)
		save()
	return count

## Removes the item (unequipping it first) and returns the Esencia gained.
func salvage_item(uid: String) -> int:
	var item := find_item(uid)
	if item.is_empty():
		return 0
	var gained := EquipmentCatalog.salvage_value(item)
	var equipment_type := str(item.get("equipment_type", ""))
	if str(equipped_by_type.get(equipment_type, "")) == uid:
		equipped_by_type[equipment_type] = ""
	equipment_inventory.erase(item)
	essence += gained
	essence_changed.emit(essence)
	inventory_changed.emit()
	SfxPlayer.play_ui("economy/item_equip.wav")
	save()
	return gained

## Each equipment type (weapon/armor/helmet/amulet/ring/boots) has its own
## slot; equipping an item replaces whatever was in that type's slot before.
## This loadout is global — it doesn't belong to any one hero.
func equip_item(uid: String) -> void:
	for item in equipment_inventory:
		if str(item.get("uid", "")) == uid:
			var equipment_type := str(item.get("equipment_type", ""))
			if equipment_type != "":
				equipped_by_type[equipment_type] = uid
			inventory_changed.emit()
			SfxPlayer.play_ui("economy/item_equip.wav")
			save()
			return

func unequip_type(equipment_type: String) -> void:
	if not equipped_by_type.has(equipment_type):
		return
	equipped_by_type[equipment_type] = ""
	inventory_changed.emit()
	SfxPlayer.play_ui("economy/item_equip.wav")
	save()

func get_equipped_item_for_type(equipment_type: String) -> Dictionary:
	var uid := str(equipped_by_type.get(equipment_type, ""))
	if uid == "":
		return {}
	for item in equipment_inventory:
		if str(item.get("uid", "")) == uid:
			return item
	return {}

## Every stat from the equipped items added up, as {stat: value} (see
## EquipmentCatalog.STATS for units).
func equipment_totals() -> Dictionary:
	var totals := {}
	for equipment_type in equipped_by_type:
		var item := get_equipped_item_for_type(equipment_type)
		if item.is_empty():
			continue
		var stats := EquipmentCatalog.item_stats(item)
		for stat in stats:
			totals[stat] = float(totals.get(stat, 0.0)) + float(stats[stat])
	# 2-piece set bonuses.
	var pieces := equipped_set_pieces()
	for set_id in pieces:
		if int(pieces[set_id]) >= EquipmentCatalog.SET_BONUS_PIECES:
			var bonus: Dictionary = EquipmentCatalog.SETS[set_id]["bonus"]
			for stat in bonus:
				totals[stat] = float(totals.get(stat, 0.0)) + float(bonus[stat])
	return totals

## Equipped pieces per set, as {set_id: count}.
func equipped_set_pieces() -> Dictionary:
	var counts := {}
	for equipment_type in equipped_by_type:
		var item := get_equipped_item_for_type(equipment_type)
		var set_id := EquipmentCatalog.set_of(str(item.get("id", "")))
		if set_id != "":
			counts[set_id] = int(counts.get(set_id, 0)) + 1
	return counts

## 4-piece set effects and legendary effects of the equipped items, as
## {effect_id: true}.
func equipped_effects() -> Dictionary:
	var effects := {}
	var pieces := equipped_set_pieces()
	for set_id in pieces:
		if int(pieces[set_id]) >= EquipmentCatalog.SET_EFFECT_PIECES:
			effects[str(EquipmentCatalog.SETS[set_id]["effect"])] = true
	for equipment_type in equipped_by_type:
		var unique := str(get_equipped_item_for_type(equipment_type).get("unique", ""))
		if unique != "":
			effects[unique] = true
	return effects

func equipment_stat(stat: String) -> float:
	return float(equipment_totals().get(stat, 0.0))

## Flat stats (damage, health) rounded, for code that works in whole units.
func get_equipped_bonus(stat: String) -> int:
	return int(round(equipment_stat(stat)))

## -- Missions --

## Adds to a generic mission counter in both periods; with `as_max` the
## counter keeps the best single value instead (e.g. level reached in a run).
func track_mission_stat(stat: String, amount: int, as_max: bool = false) -> void:
	if amount <= 0:
		return
	for period in ["daily", "weekly"]:
		var bucket: Dictionary = mission_stats[period]
		bucket[stat] = maxi(int(bucket.get(stat, 0)), amount) if as_max else int(bucket.get(stat, 0)) + amount
	missions_changed.emit()

var _daily_cache_seed := -1
var _daily_cache: Array = []

## Today's missions: DAILY_SLOTS drawn from DAILY_POOL, easiest first.
func daily_missions() -> Array:
	var day_seed := int(daily_reset_at)
	if day_seed == _daily_cache_seed:
		return _daily_cache
	var rng := RandomNumberGenerator.new()
	rng.seed = day_seed
	var picked: Array = []
	for tier in [1, 2, 3]:
		var candidates: Array = DAILY_POOL.filter(func(m): return int(m.tier) == tier)
		for i in int(DAILY_SLOTS.get(tier, 0)):
			if candidates.is_empty():
				break
			picked.append(candidates.pop_at(rng.randi_range(0, candidates.size() - 1)))
	_daily_cache_seed = day_seed
	_daily_cache = picked
	return picked

func weekly_missions() -> Array:
	return WEEKLY_MISSIONS

func missions_for(period: String) -> Array:
	return weekly_missions() if period == "weekly" else daily_missions()

func mission_progress(mission: Dictionary) -> int:
	var type := str(mission.get("type", ""))
	if type.begins_with("stat:"):
		var bucket: Dictionary = mission_stats["weekly" if str(mission.get("period", "")) == "weekly" else "daily"]
		return int(bucket.get(type.trim_prefix("stat:"), 0))
	match type:
		"daily_kills": return daily_kills
		"daily_gold": return daily_gold
		"daily_runs": return daily_runs
		"daily_chests": return daily_chests
		"weekly_kills": return weekly_kills
		"weekly_gold": return weekly_gold
		"weekly_runs": return weekly_runs
		"weekly_chests": return weekly_chests
	return 0

func _claimed_list(mission: Dictionary) -> Array:
	return claimed_weekly_missions if str(mission.get("period", "")) == "weekly" else claimed_daily_missions

func is_mission_claimed(mission: Dictionary) -> bool:
	return _claimed_list(mission).has(str(mission.get("id", "")))

func can_claim_mission(mission: Dictionary) -> bool:
	if is_mission_claimed(mission):
		return false
	return mission_progress(mission) >= int(mission.get("target", 0))

func find_mission(id: String) -> Dictionary:
	for entry in DAILY_POOL:
		if str(entry.get("id", "")) == id:
			return entry
	for entry in WEEKLY_MISSIONS:
		if str(entry.get("id", "")) == id:
			return entry
	return {}

func claim_mission(id: String) -> bool:
	var mission := find_mission(id)
	if mission.is_empty() or not can_claim_mission(mission):
		return false
	_grant_mission(mission)
	SfxPlayer.play("economy/purchase_success.wav", false)
	missions_changed.emit()
	save()
	return true

func _grant_mission(mission: Dictionary) -> void:
	_claimed_list(mission).append(str(mission.get("id", "")))
	var reward_gold := int(mission.get("gold", 0))
	var reward_gems := int(mission.get("gems", 0))
	if reward_gold > 0:
		gold += reward_gold
		gold_changed.emit(gold)
	if reward_gems > 0:
		gems += reward_gems
		gems_changed.emit(gems)

## Claims every finished mission of a period at once; returns how many.
func claim_all_missions(period: String) -> int:
	var count := 0
	for mission in missions_for(period):
		if can_claim_mission(mission):
			_grant_mission(mission)
			count += 1
	if count > 0:
		SfxPlayer.play("economy/purchase_success.wav", false)
		missions_changed.emit()
		save()
	return count

func claimable_mission_count(period: String) -> int:
	var count := 0
	for mission in missions_for(period):
		if can_claim_mission(mission):
			count += 1
	return count

## Whether a period has anything to collect: a finished mission or a chest.
func has_claimables(period: String) -> bool:
	if claimable_mission_count(period) > 0:
		return true
	for milestone in milestones_for(period):
		if can_claim_milestone(period, int(milestone.threshold)):
			return true
	return false

func has_claimable_missions() -> bool:
	return has_claimables("daily") or has_claimables("weekly")

## Activity track: every claimed mission adds its `points`; chests unlock at
## these point thresholds, on top of each mission's own reward. Both periods
## add up to ACTIVITY_MAX when everything is claimed.
const ACTIVITY_MAX := 100
const DAILY_MILESTONES := [
	{"threshold": 20, "gold": 30, "gems": 0, "essence": 0},
	{"threshold": 40, "gold": 40, "gems": 0, "essence": 10},
	{"threshold": 60, "gold": 0, "gems": 1, "essence": 20},
	{"threshold": 80, "gold": 60, "gems": 0, "essence": 0},
	{"threshold": 100, "gold": 100, "gems": 2, "essence": 40},
]
const WEEKLY_MILESTONES := [
	{"threshold": 25, "gold": 80, "gems": 0, "essence": 30},
	{"threshold": 50, "gold": 160, "gems": 2, "essence": 50},
	{"threshold": 75, "gold": 280, "gems": 4, "essence": 80},
	{"threshold": 100, "gold": 450, "gems": 8, "item": "weekly_milestone"},
]
var claimed_daily_milestones: Array = []
var claimed_weekly_milestones: Array = []

func milestones_for(period: String) -> Array:
	return WEEKLY_MILESTONES if period == "weekly" else DAILY_MILESTONES

func claimed_milestones_for(period: String) -> Array:
	return claimed_weekly_milestones if period == "weekly" else claimed_daily_milestones

## JSON may deserialize a saved threshold as either int or float. Compare the
## numeric value explicitly so a claimed chest cannot become claimable again
## after loading the save.
func is_milestone_claimed(period: String, threshold: int) -> bool:
	for value in claimed_milestones_for(period):
		if (value is int or value is float) and int(value) == threshold:
			return true
	return false

## Activity points earned this period (sum of the claimed missions' points).
func activity_points(period: String) -> int:
	var total := 0
	for id in (claimed_weekly_missions if period == "weekly" else claimed_daily_missions):
		total += int(find_mission(str(id)).get("points", 0))
	return mini(total, ACTIVITY_MAX)

func can_claim_milestone(period: String, threshold: int) -> bool:
	return not is_milestone_claimed(period, threshold) and activity_points(period) >= threshold

func claim_milestone(period: String, threshold: int) -> bool:
	return claim_weekly_milestone(threshold) if period == "weekly" else claim_daily_milestone(threshold)

func can_claim_daily_milestone(threshold: int) -> bool:
	return can_claim_milestone("daily", threshold)

func can_claim_weekly_milestone(threshold: int) -> bool:
	return can_claim_milestone("weekly", threshold)

func claim_daily_milestone(threshold: int) -> bool:
	if not can_claim_daily_milestone(threshold):
		return false
	var entry: Dictionary = DAILY_MILESTONES.filter(func(m): return int(m.threshold) == threshold)[0]
	claimed_daily_milestones.append(threshold)
	_grant_milestone_reward(entry)
	return true

func claim_weekly_milestone(threshold: int) -> bool:
	if not can_claim_weekly_milestone(threshold):
		return false
	var entry: Dictionary = WEEKLY_MILESTONES.filter(func(m): return int(m.threshold) == threshold)[0]
	claimed_weekly_milestones.append(threshold)
	_grant_milestone_reward(entry)
	return true

## Thresholds of a period's chests that are ready to open, lowest first.
func claimable_milestones(period: String) -> Array[int]:
	var ready: Array[int] = []
	for milestone in milestones_for(period):
		if can_claim_milestone(period, int(milestone.threshold)):
			ready.append(int(milestone.threshold))
	return ready

## Opens every ready chest of a period at once (one sound, one save);
## returns how many were opened.
func claim_all_milestones(period: String) -> int:
	var ready := claimable_milestones(period)
	for threshold in ready:
		var entry: Dictionary = milestones_for(period).filter(func(m): return int(m.threshold) == threshold)[0]
		claimed_milestones_for(period).append(threshold)
		_grant_milestone_reward(entry, false)
	if not ready.is_empty():
		SfxPlayer.play("economy/chest_open.wav", false)
		missions_changed.emit()
		save()
	return ready.size()

## `finish` plays the chest sound, notifies and saves; claim_all_milestones
## turns it off to do that once for the whole batch.
func _grant_milestone_reward(entry: Dictionary, finish: bool = true) -> void:
	var reward_gold := int(entry.get("gold", 0))
	var reward_gems := int(entry.get("gems", 0))
	if reward_gold > 0:
		gold += reward_gold
		gold_changed.emit(gold)
	if reward_gems > 0:
		gems += reward_gems
		gems_changed.emit(gems)
	add_essence(int(entry.get("essence", 0)))
	var loot_source := str(entry.get("item", ""))
	if loot_source != "":
		var drop := roll_loot(loot_source)
		var item := _grant_item(str(drop["rarity"]), str(drop["id"]))
		inventory_changed.emit()
		add_notification("Objeto obtenido: %s (%s)" % [str(item.get("name", "")), str(EquipmentCatalog.RARITY_LABELS.get(str(item["rarity"]), "")).to_lower()])
	if not finish:
		return
	SfxPlayer.play("economy/chest_open.wav", false)
	missions_changed.emit()
	save()

func refresh_energy() -> void:
	if energy >= MAX_ENERGY:
		return
	var now := GameClock.now()
	if energy_timestamp > now:
		# GameClock went back: that energy was recovered ahead of time, so the
		# next one waits for it. At most what a full refill takes, which is
		# all that could be gained.
		energy_timestamp = minf(energy_timestamp, now + MAX_ENERGY * ENERGY_INTERVAL)
		return
	var recovered := int((now - energy_timestamp) / ENERGY_INTERVAL)
	if recovered > 0:
		energy = mini(MAX_ENERGY, energy + recovered)
		# Advance by exact interval multiples (not "now") so the countdown to
		# the following point keeps its correct phase instead of resetting.
		energy_timestamp += recovered * ENERGY_INTERVAL
		energy_changed.emit(energy)
		_autosave()

## Las pruebas automáticas (tools/run_tests.gd) lo apagan para no tocar el
## guardado real del jugador.
var persistence_enabled := true

## Writes everything now. True once it is verified on disk; false when it
## failed (it stays dirty and is retried) or an open batch postponed it.
func save() -> bool:
	if _save_batch_depth > 0:
		_save_dirty = true
		return false
	_refresh_run_snapshot()
	if not persistence_enabled:
		_save_dirty = false
		return true
	_wait_for_background_save()
	var ok := _store_payload(save_payload())
	_save_dirty = not ok
	_background_save_queued = false
	return ok

## For saves the game does on its own (energy, resets): never a hitch in the
## middle of a run.
func _autosave() -> void:
	if screen == "playing":
		save_in_background()
	else:
		save()

## What the last verified write left in the main save: its MD5, and the keys
## in it that save_payload() doesn't know (kept as they are). While the file
## still matches, a save doesn't need to read and parse it again. Only
## _store_payload() touches these, and two of those never overlap.
var _stored_md5 := ""
var _stored_extra := {}

func _store_payload(payload: Dictionary) -> bool:
	var main_ok := _stored_md5 != "" and FileAccess.file_exists(_save_path) and FileAccess.get_md5(_save_path) == _stored_md5
	if not main_ok:
		var data := _read_save_file(_save_path)
		main_ok = not data.is_empty()
		if not main_ok:
			data = _read_save()
		_stored_extra = {}
		for key in data:
			if not payload.has(key):
				_stored_extra[key] = data[key]
	var text := _signed(JSON.stringify(_stored_extra.merged(payload, true)))
	var ok := _write_save(text, main_ok)
	_stored_md5 = text.md5_text() if ok else ""
	return ok

## Same as save(), but the slow part (reading, verifying and writing the file:
## a visible hitch with a full map) runs on another thread. For saves during a
## run (autosave, gold, level-ups, pause, boss): leaving the app or a purchase
## must know the file is written before going on. save() and load_save() wait
## for a write still in progress, so two never overlap and the newest always
## lands last. Asking again while one is still writing doesn't wait: the next
## tick (1 s) writes the newest state.
var _background_save := -1
var _background_save_ok := true # set by the thread, read once it finished
var _background_save_queued := false

func save_in_background() -> void:
	if _save_batch_depth > 0:
		_save_dirty = true
		return
	_collect_background_save()
	if _background_save != -1:
		_save_dirty = true
		_background_save_queued = true
		return
	_background_save_queued = false
	_refresh_run_snapshot()
	if not persistence_enabled:
		_save_dirty = false
		return
	# The thread gets its own copy. The run snapshot is already one: it is
	# built fresh every time and never edited.
	var run = active_run if not active_run.is_empty() else null
	var payload := save_payload()
	payload.erase("active_run")
	payload = payload.duplicate(true)
	payload["active_run"] = run
	_background_save = WorkerThreadPool.add_task(func(): _background_save_ok = _store_payload(payload), false, "Emberfall autosave")
	_save_dirty = false

## Closes a background write that already finished, without waiting.
func _collect_background_save() -> void:
	if _background_save != -1 and WorkerThreadPool.is_task_completed(_background_save):
		_wait_for_background_save()

func _wait_for_background_save() -> void:
	if _background_save == -1:
		return
	WorkerThreadPool.wait_for_task_completion(_background_save)
	_background_save = -1
	if not _background_save_ok:
		_save_dirty = true # retried by the next tick

func _exit_tree() -> void:
	_wait_for_background_save()

## A live run refreshes its snapshot right before every write; a run that
## already ended returns {} and leaves active_run as end_run() set it.
func _refresh_run_snapshot() -> void:
	if not _run_snapshot_provider.is_valid():
		return
	var snapshot = _run_snapshot_provider.call()
	if snapshot is Dictionary and is_valid_run_snapshot(snapshot):
		active_run = snapshot

## Everything save() persists, as the JSON-ready dictionary written to disk.
func save_payload() -> Dictionary:
	return {
		"active_run": active_run if not active_run.is_empty() else null,
		"save_version": SAVE_FORMAT_VERSION,
		"energy": energy, "energy_timestamp": energy_timestamp, "gold": gold, "high_score": high_score,
		"damage": permanent_damage, "health": permanent_health, "speed": permanent_speed, "gems": gems, "essence": essence,
		"hourglasses": hourglasses, "hourglass_ends_at": hourglass_ends_at, "hourglass_seen_at": _hourglass_seen_at,
		"hourglass_ad_at": hourglass_ad_at, "login_claims": login_claims, "login_last_day": login_last_day,
		"permanent_upgrades": permanent_upgrades, "upgrades_version": UpgradeCatalog.VERSION, "run_stats": run_stats, "unlocked_abilities": unlocked_abilities,
		"hero_stats": hero_stats, "unlocked_weapons": unlocked_weapons,
		"discovered_abilities": discovered_abilities, "discovered_evolutions": discovered_evolutions, "bestiary": bestiary,
		"music": music_enabled, "effects": effects_enabled, "tutorial_completed": tutorial_completed,
		"music_volume": music_volume, "effects_volume": effects_volume,
		"vibration": vibration_enabled, "reduce_motion": reduce_motion, "show_run_stats": show_run_stats, "show_fps": show_fps, "graphics_quality": graphics_quality, "joystick_size": joystick_size, "language": language,
		"level": level, "experience": experience, "experience_to_next": experience_to_next,
		"selected_character_id": str(_hero_waiting.get("id", selected_character_id)), "selected_character_texture": _hero_waiting.get("texture", selected_character_texture),
		"selected_character_sprite_folder": _hero_waiting.get("folder", selected_character_sprite_folder),
		"selected_map_id": str(selected_map_id), "notifications": notifications,
		"highest_stage_cleared": highest_stage_cleared, "dungeons_cleared": dungeons_cleared, "first_clears": first_clears,
		"dungeon_levels": dungeon_levels, "dungeon_entry_day": dungeon_entry_day,
		"claimed_free_offers": claimed_free_offers, "free_offers_day": free_offers_day,
		"processed_purchases": processed_purchases, "purchase_log": purchase_log, "cloud": cloud_state, "clock": GameClock.snapshot(),
		"owned_characters": owned_characters.map(func(id): return str(id)),
		"equipment_inventory": equipment_inventory, "equipped_by_type": equipped_by_type,
		"next_item_uid": _next_item_uid,
		"daily_reset_at": daily_reset_at, "weekly_reset_at": weekly_reset_at,
		"daily_kills": daily_kills, "daily_gold": daily_gold, "daily_runs": daily_runs, "daily_chests": daily_chests,
		"weekly_kills": weekly_kills, "weekly_gold": weekly_gold, "weekly_runs": weekly_runs, "weekly_chests": weekly_chests,
		"claimed_daily_missions": claimed_daily_missions, "claimed_weekly_missions": claimed_weekly_missions,
		"mission_stats": mission_stats,
		"claimed_daily_milestones": claimed_daily_milestones, "claimed_weekly_milestones": claimed_weekly_milestones,
	}

## -- Cloud save (scripts/systems/cloud_save.gd) ------------------------------
## What this phone knows about its cloud copy: ids it wrote or took (newest
## last), the last one confirmed, when, and the progress it had.
var cloud_state: Dictionary = {}

## Settings of the phone, not progress: they stay when a cloud copy arrives.
const DEVICE_KEYS := ["music", "effects", "music_volume", "effects_volume", "vibration", "reduce_motion", "show_run_stats", "show_fps", "graphics_quality", "joystick_size", "language", "clock"]
## Change on their own with the clock: not a reason to make a new copy.
const CLOCK_KEYS := ["energy", "energy_timestamp", "hourglass_seen_at", "daily_reset_at", "weekly_reset_at"]

## The progress, without phone settings, the half-played run or cloud data.
func cloud_profile() -> Dictionary:
	var profile := save_payload()
	for key in DEVICE_KEYS + ["active_run", "cloud"]:
		profile.erase(key)
	return profile

## Same text for the same progress, also after a trip through the save file
## (JSON turns every number into a float).
func progress_fingerprint() -> String:
	var profile := cloud_profile()
	for key in CLOCK_KEYS:
		profile.erase(key)
	return JSON.stringify(JSON.parse_string(JSON.stringify(profile)), "", true).md5_text()

## Nothing played or paid for: replacing it loses nothing.
func is_fresh_profile() -> bool:
	return level <= 1 and experience <= 0 and highest_stage_cleared <= 0 and dungeons_cleared <= 0 \
			and _safe_int(run_stats.get("lifetime_kills"), 0) <= 0 and processed_purchases.is_empty() and active_run.is_empty()

func progress_summary() -> Dictionary:
	return {"level": level, "stage": highest_stage_cleared, "gold": gold, "gems": gems}

## Replaces this phone's progress with a cloud copy. Keeps its settings,
## delivers the purchases only it had, and leaves the old progress in a file
## next to the save. False (and nothing changed) if it can't be saved.
func adopt_cloud_profile(profile: Dictionary, state: Dictionary) -> bool:
	var before := save_payload().duplicate(true)
	if persistence_enabled:
		var file := FileAccess.open(_save_path.get_basename() + ".antes_de_nube.json", FileAccess.WRITE)
		if file == null or not file.store_string(_signed(JSON.stringify(before))):
			return false
		file.close()
	var data := profile.duplicate(true)
	for key in DEVICE_KEYS:
		data[key] = before[key]
	data.erase("active_run")
	data["cloud"] = state
	load_data(_migrate_save(data))
	# Before the purchases: if any is added, the next sync uploads it.
	cloud_state["fingerprint"] = progress_fingerprint()
	absorb_purchases(before["purchase_log"])
	if save():
		return true
	load_data(before)
	_save_dirty = true
	return false

const SAVE_FORMAT_VERSION := 1

## GDScript's int()/float()/str() throw a script error and abort the calling
## function when given an incompatible Variant type (e.g. int() on a
## Dictionary) instead of failing gracefully — confirmed by hand. A hand-edited
## or corrupted save can easily put the wrong JSON type under a known key, so
## every read in load_save() goes through one of these instead of a bare
## conversion, falling back to `default` rather than aborting mid-load.
func _safe_int(value: Variant, default: int) -> int:
	return int(value) if value is int or value is float else default

func _safe_float(value: Variant, default: float) -> float:
	return float(value) if value is int or value is float else default

func _safe_bool(value: Variant, default: bool) -> bool:
	return value if value is bool else default

func _safe_string(value: Variant, default: String) -> String:
	return str(value) if value is String or value is StringName else default

## Upgrades a save's data to SAVE_FORMAT_VERSION before load_save() reads it.
## A save with no "save_version" predates this field and is treated as 0.
## No migrations exist yet (this is still version 1) — add a branch here
## each time SAVE_FORMAT_VERSION increases, so old saves keep loading.
func _migrate_save(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return data
	var version := _safe_int(data.get("save_version"), 0)
	if version < 1:
		pass # nothing to transform yet, version 0 and 1 share the same shape
	data["save_version"] = SAVE_FORMAT_VERSION
	return data

func load_save() -> void:
	_wait_for_background_save()
	var data := _read_save()
	GameClock.restore(data.get("clock"))
	load_data(_migrate_save(data))

## A save from before the current tree (UpgradeCatalog.VERSION) starts it over
## and gets back all the gold it had spent. Once: what is saved next carries the
## new version. Returns the gold given back.
func _reset_old_tree(data: Dictionary) -> int:
	if _safe_int(data.get("upgrades_version"), 0) >= UpgradeCatalog.VERSION:
		return 0
	var levels := {}
	var stored = data.get("permanent_upgrades", {})
	if stored is Dictionary:
		for id in stored:
			levels[str(id)] = _safe_int(stored[id], 0)
	for id: String in UpgradeCatalog.LEGACY_IDS:
		levels[id] = _safe_int(data.get(id), 0)
	var back := UpgradeCatalog.spent(levels)
	gold = maxi(0, _safe_int(data.get("gold"), 0)) + back
	permanent_damage = 0
	permanent_health = 0
	permanent_speed = 0
	permanent_upgrades = {}
	return back

## Applies a save dictionary (already migrated). Split from load_save() so
## the tests can feed it data without touching the player's file.
func load_data(data: Dictionary) -> void:
	energy =clampi(_safe_int(data.get("energy"), MAX_ENERGY), 0, ENERGY_OVERFLOW_CAP)
	energy_timestamp = _safe_float(data.get("energy_timestamp"), GameClock.now())
	gold = maxi(0, _safe_int(data.get("gold"), 0))
	gems = maxi(0, _safe_int(data.get("gems"), 0))
	essence = maxi(0, _safe_int(data.get("essence"), 0))
	hourglasses = maxi(0, _safe_int(data.get("hourglasses"), 0))
	hourglass_ends_at = maxf(0.0, _safe_float(data.get("hourglass_ends_at"), 0.0))
	_hourglass_seen_at = maxf(0.0, _safe_float(data.get("hourglass_seen_at"), 0.0))
	hourglass_ad_at = maxf(0.0, _safe_float(data.get("hourglass_ad_at"), 0.0))
	login_claims = maxi(0, _safe_int(data.get("login_claims"), 0))
	login_last_day = maxi(-1, _safe_int(data.get("login_last_day"), -1))
	high_score = maxi(0, _safe_int(data.get("high_score"), 0))
	permanent_damage = clampi(_safe_int(data.get("damage"), 0), 0, 10)
	# Vitalidad (up to 10 levels of ½ heart) became Escudos (3): the levels
	# past it are paid back once (the save then holds the new max).
	var saved_health := clampi(_safe_int(data.get("health"), 0), 0, 10)
	permanent_health = mini(saved_health, UpgradeCatalog.max_level("health"))
	gold += UpgradeCatalog.cost_between("health", permanent_health, saved_health)
	permanent_speed = clampi(_safe_int(data.get("speed"), 0), 0, 10)
	permanent_upgrades = {}
	var stored_upgrades = data.get("permanent_upgrades", {})
	if stored_upgrades is Dictionary:
		for key in stored_upgrades:
			gold += UpgradeCatalog.refund(str(key), _safe_int(stored_upgrades[key], 0))
			if UpgradeCatalog.has(str(key)) and str(key) not in UpgradeCatalog.LEGACY_IDS:
				permanent_upgrades[str(key)] = clampi(_safe_int(stored_upgrades[key], 0), 0, UpgradeCatalog.max_level(str(key)))
	var tree_refund := _reset_old_tree(data)
	var stored_stats = data.get("run_stats", {})
	if stored_stats is Dictionary:
		for key in run_stats.keys():
			run_stats[key] = maxi(0, _safe_int(stored_stats.get(key), 0))
	unlocked_abilities.clear()
	var stored_unlocked = data.get("unlocked_abilities", [])
	if stored_unlocked is Array:
		for id in stored_unlocked:
			if id is String and AbilityCatalog.UNLOCKS.has(id) and id not in unlocked_abilities:
				unlocked_abilities.append(id)
	hero_stats = {}
	var stored_hero_stats = data.get("hero_stats", {})
	if stored_hero_stats is Dictionary:
		for hero_id in stored_hero_stats:
			var entry = stored_hero_stats[hero_id]
			if AbilityCatalog.WEAPON_CHALLENGES.has(str(hero_id)) and entry is Dictionary:
				var clean := {}
				for key in entry:
					clean[str(key)] = maxi(0, _safe_int(entry[key], 0))
				hero_stats[str(hero_id)] = clean
	unlocked_weapons.clear()
	var stored_weapons = data.get("unlocked_weapons", [])
	if stored_weapons is Array:
		for id in stored_weapons:
			if id is String and AbilityCatalog.is_weapon(id) and AbilityCatalog.WEAPON_CHALLENGES.has(AbilityCatalog.weapon_hero_id(id)) and id not in unlocked_weapons:
				unlocked_weapons.append(id)
	_load_ability_ids(data.get("discovered_abilities", []), discovered_abilities)
	_load_ability_ids(data.get("discovered_evolutions", []), discovered_evolutions)
	bestiary = {}
	var stored_bestiary = data.get("bestiary", {})
	if stored_bestiary is Dictionary:
		for key in stored_bestiary:
			if BestiaryCatalog.has(str(key)):
				bestiary[str(key)] = maxi(0, _safe_int(stored_bestiary[key], 0))
	music_enabled = _safe_bool(data.get("music"), true)
	effects_enabled = _safe_bool(data.get("effects"), true)
	music_volume = clampf(_safe_float(data.get("music_volume"), 1.0), 0.0, 1.0)
	effects_volume = clampf(_safe_float(data.get("effects_volume"), 1.0), 0.0, 1.0)
	apply_audio_volumes()
	tutorial_completed = _safe_bool(data.get("tutorial_completed"), false)
	vibration_enabled = _safe_bool(data.get("vibration"), true)
	reduce_motion = _safe_bool(data.get("reduce_motion"), false)
	show_run_stats = _safe_bool(data.get("show_run_stats"), true)
	show_fps = _safe_bool(data.get("show_fps"), false)
	graphics_quality = clampi(_safe_int(data.get("graphics_quality"), GRAPHICS_HIGH), 0, GRAPHICS_HIGH)
	joystick_size = clampi(_safe_int(data.get("joystick_size"), 1), 0, JOYSTICK_SCALES.size() - 1)
	language = str(data.get("language", "auto"))
	if not language in ["auto", "es", "en"]:
		language = "auto"
	level = maxi(1, _safe_int(data.get("level"), 1))
	experience = maxi(0, _safe_int(data.get("experience"), 0))
	experience_to_next = maxi(1, _safe_int(data.get("experience_to_next"), 100))
	var stored_selected_id := _safe_string(data.get("selected_character_id"), "")
	_hero_waiting = {}
	selected_character_id = StringName(stored_selected_id) if stored_selected_id != "" else &"variante_01"
	selected_character_texture = _safe_string(data.get("selected_character_texture"), "")
	selected_character_sprite_folder = _safe_string(data.get("selected_character_sprite_folder"), "")
	selected_map_id = StringName(_safe_string(data.get("selected_map_id"), ""))
	var stored_notifications = data.get("notifications", [])
	notifications = stored_notifications if stored_notifications is Array else []
	if tree_refund > 0:
		# Not add_notification(): this isn't the moment for its sound.
		notifications.push_front({"text": "El árbol de mejoras cambió. Te devolvimos %d de oro." % tree_refund, "read": false, "timestamp": Time.get_unix_time_from_system()})
	highest_stage_cleared = clampi(_safe_int(data.get("highest_stage_cleared"), 0), 0, STAGE_COUNT)
	dungeons_cleared = maxi(0, _safe_int(data.get("dungeons_cleared"), 0))
	dungeon_levels = {}
	var stored_levels = data.get("dungeon_levels", {})
	if stored_levels is Dictionary:
		for id in stored_levels:
			dungeon_levels[str(id)] = clampi(_safe_int(stored_levels[id], 1), 1, DUNGEON_MAX_LEVEL)
	dungeon_entry_day = {}
	var stored_days = data.get("dungeon_entry_day", {})
	if stored_days is Dictionary:
		for id in stored_days:
			dungeon_entry_day[str(id)] = _safe_int(stored_days[id], -1)
	var stored_first_clears = data.get("first_clears", [])
	first_clears = (stored_first_clears as Array).filter(func(v): return v is String) if stored_first_clears is Array else []
	var stored_purchases = data.get("processed_purchases", [])
	processed_purchases = (stored_purchases as Array).filter(func(v): return v is String) if stored_purchases is Array else []
	purchase_log = {}
	var stored_log = data.get("purchase_log", {})
	if stored_log is Dictionary:
		for token in stored_log:
			if stored_log[token] is String and processed_purchases.has(token):
				purchase_log[token] = stored_log[token]
	var stored_cloud = data.get("cloud", {})
	cloud_state = stored_cloud if stored_cloud is Dictionary and stored_cloud.get("ids", []) is Array else {}
	var stored_claimed_free_offers = data.get("claimed_free_offers", [])
	claimed_free_offers = (stored_claimed_free_offers as Array).filter(func(v): return v is String) if stored_claimed_free_offers is Array else []
	free_offers_day = _safe_int(data.get("free_offers_day", -1), -1)
	var stored_owned = data.get("owned_characters", [])
	owned_characters = (stored_owned as Array).filter(func(id): return id is String or id is StringName).map(func(id): return StringName(str(id))) if stored_owned is Array else []
	if owned_characters.is_empty():
		owned_characters = [&"variante_01"]
	if not owned_characters.has(&"variante_01"):
		owned_characters.append(&"variante_01")
	var stored_equipment = data.get("equipment_inventory", [])
	equipment_inventory = (stored_equipment as Array).filter(func(item): return item is Dictionary) if stored_equipment is Array else []
	# Items from before EquipmentCatalog become level-1 items of the same
	# recipe and rarity (same uid, so equipped slots still point at them).
	for i in equipment_inventory.size():
		if EquipmentCatalog.is_legacy(equipment_inventory[i]):
			equipment_inventory[i] = EquipmentCatalog.convert_legacy(equipment_inventory[i])
		EquipmentCatalog.remove_regen_affix(equipment_inventory[i])
	# Never trust the stored counter alone — also scan existing items in case
	# this save predates it (their uids came from the old, collision-prone
	# Time.get_ticks_msec() scheme) or it was hand-edited to something stale.
	_next_item_uid = maxi(0, _safe_int(data.get("next_item_uid"), 0))
	for item in equipment_inventory:
		var uid := str(item.get("uid", ""))
		var last_underscore := uid.rfind("_")
		if last_underscore == -1:
			continue
		var suffix := uid.substr(last_underscore + 1)
		if suffix.is_valid_int():
			_next_item_uid = maxi(_next_item_uid, int(suffix))
	var stored_equipped = data.get("equipped_by_type", {})
	equipped_by_type = stored_equipped if stored_equipped is Dictionary else {}
	for equipment_type in EQUIPMENT_TYPES:
		var current_value = equipped_by_type.get(equipment_type)
		if not (current_value is String or current_value is StringName):
			equipped_by_type[equipment_type] = ""
	daily_reset_at = _safe_float(data.get("daily_reset_at"), GameClock.now())
	weekly_reset_at = _safe_float(data.get("weekly_reset_at"), GameClock.now())
	daily_kills = maxi(0, _safe_int(data.get("daily_kills"), 0))
	daily_gold = maxi(0, _safe_int(data.get("daily_gold"), 0))
	daily_runs = maxi(0, _safe_int(data.get("daily_runs"), 0))
	daily_chests = maxi(0, _safe_int(data.get("daily_chests"), 0))
	weekly_kills = maxi(0, _safe_int(data.get("weekly_kills"), 0))
	weekly_gold = maxi(0, _safe_int(data.get("weekly_gold"), 0))
	weekly_runs = maxi(0, _safe_int(data.get("weekly_runs"), 0))
	weekly_chests = maxi(0, _safe_int(data.get("weekly_chests"), 0))
	var stored_daily_claimed = data.get("claimed_daily_missions", [])
	claimed_daily_missions = stored_daily_claimed if stored_daily_claimed is Array else []
	var stored_weekly_claimed = data.get("claimed_weekly_missions", [])
	claimed_weekly_missions = stored_weekly_claimed if stored_weekly_claimed is Array else []
	mission_stats = {"daily": {}, "weekly": {}}
	var stored_mission_stats = data.get("mission_stats", {})
	if stored_mission_stats is Dictionary:
		for period in ["daily", "weekly"]:
			var bucket = stored_mission_stats.get(period, {})
			if bucket is Dictionary:
				for key in bucket:
					mission_stats[period][str(key)] = maxi(0, _safe_int(bucket[key], 0))
	_daily_cache_seed = -1
	var stored_daily_milestones = data.get("claimed_daily_milestones", [])
	claimed_daily_milestones = []
	if stored_daily_milestones is Array:
		for value in stored_daily_milestones:
			if (value is int or value is float) and not claimed_daily_milestones.has(int(value)):
				claimed_daily_milestones.append(int(value))
	var stored_weekly_milestones = data.get("claimed_weekly_milestones", [])
	claimed_weekly_milestones = []
	if stored_weekly_milestones is Array:
		for value in stored_weekly_milestones:
			if (value is int or value is float) and not claimed_weekly_milestones.has(int(value)):
				claimed_weekly_milestones.append(int(value))
	# Last: it checks scenario unlocks and owned heroes loaded above. A
	# snapshot that is missing, broken or from another version is dropped
	# without blocking the game (the profile itself still loads).
	var stored_run = data.get("active_run")
	active_run = stored_run if is_valid_run_snapshot(stored_run) else {}
	if stored_run is Dictionary and active_run.is_empty():
		push_warning("Emberfall: se descartó una partida guardada incompatible o dañada")

const BACKUP_PATH := "user://emberfall_save.bak.json"
const TEMP_PATH := "user://emberfall_save.tmp.json"
# Only the automated tests point these somewhere else.
var _save_path := SAVE_PATH
var _backup_path := BACKUP_PATH
var _temp_path := TEMP_PATH

## Falls back to the backup whenever the main save comes back empty —
## whether that's because it's missing, unreadable, or corrupt JSON. A
## genuinely fresh install (no backup either) just returns the empty dict.
func _read_save() -> Dictionary:
	var data := _read_save_file(_save_path)
	if not data.is_empty():
		return data
	if not FileAccess.file_exists(_backup_path):
		return data
	push_warning("Emberfall: save principal ilegible o ausente, usando backup")
	return _read_save_file(_backup_path)

func _read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Emberfall: no se pudo abrir %s (error %d)" % [path, FileAccess.get_open_error()])
		return {}
	var text := file.get_as_text()
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return {}
	if not _signature_ok(text):
		push_warning("Emberfall: %s no tiene una firma válida" % path)
		if _require_signature:
			return {}
	parsed.erase("sig")
	return parsed

## The save starts with {"sig":"<64 hex>", an HMAC of everything after it: an
## edited file counts as damaged and the backup is used instead. It only makes
## cheating harder: the key travels inside the game.
const SIGNATURE_KEY := "emberfall/guardado/1/%s"
const SIGNATURE_START := "{\"sig\":\""
const SIGNATURE_SIZE := 64
## Debug builds accept unsigned or edited saves, to test with them and to keep
## the ones from before the signature.
var _require_signature := not OS.is_debug_build()

func _signature_of(body: String) -> String:
	var key := (SIGNATURE_KEY % "ceniza-y-brasa").sha256_buffer()
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key, body.to_utf8_buffer()).hex_encode()

## `text` is a JSON object with at least one key.
func _signed(text: String) -> String:
	var body := text.substr(1)
	return SIGNATURE_START + _signature_of(body) + "\"," + body

func _signature_ok(text: String) -> bool:
	if not text.begins_with(SIGNATURE_START):
		return false
	var body_at := SIGNATURE_START.length() + SIGNATURE_SIZE + 2
	return text.substr(SIGNATURE_START.length(), SIGNATURE_SIZE) == _signature_of(text.substr(body_at))

## Write-temp-verify-replace: never touches the main save or its backup
## until the new data is confirmed to round-trip through the JSON parser,
## and never promotes a corrupt main save (`main_ok` false) into the backup
## slot. The main save becomes the backup by renaming it: closing the app
## between the two renames leaves the backup, which _read_save() picks up.
## True when the new data is in place.
func _write_save(text: String, main_ok: bool) -> bool:
	var temp_file := FileAccess.open(_temp_path, FileAccess.WRITE)
	if temp_file == null:
		push_error("Emberfall: no se pudo escribir el guardado temporal (error %d)" % FileAccess.get_open_error())
		return false
	temp_file.store_string(text)
	temp_file.close()
	if _read_save_file(_temp_path).is_empty():
		push_error("Emberfall: el guardado temporal no se pudo verificar, se descarta")
		DirAccess.remove_absolute(_temp_path)
		return false
	if main_ok:
		if FileAccess.file_exists(_backup_path):
			DirAccess.remove_absolute(_backup_path)
		DirAccess.rename_absolute(_save_path, _backup_path)
	if FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(_save_path)
	var error := DirAccess.rename_absolute(_temp_path, _save_path)
	if error != OK:
		push_error("Emberfall: no se pudo reemplazar el guardado (error %d)" % error)
	return error == OK
