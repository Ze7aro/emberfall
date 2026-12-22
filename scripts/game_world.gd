extends Node2D

## Short in-run banner (hordes, élites, chests, evolutions); ui.gd shows it.
signal announced(text: String, color: Color)

const BOSS_TIME := 900.0
const GOLD := Color("e8b84a")
const DANGER := Color("e86958")
const VIOLET := Color("b07cff")

## Élites (drop a chest) every 90-120 s until the boss shows up.
const ELITE_INTERVAL_MIN := 90.0
const ELITE_INTERVAL_MAX := 120.0
## Scripted wave events on top of the regular spawn curve: "ring" closes a
## circle around the player, "swarm" sends a fast column from one side, and
## "miniboss" brings a tier-2 élite that drops an epic chest.
const WAVE_EVENTS := [
	{"time": 188.0, "type": "ring"},
	{"time": 300.0, "type": "swarm"},
	{"time": 413.0, "type": "ring"},
	{"time": 450.0, "type": "miniboss"},
	{"time": 525.0, "type": "swarm"},
	{"time": 638.0, "type": "ring"},
	{"time": 750.0, "type": "swarm"},
	{"time": 825.0, "type": "ring"},
]
## Chance per regular kill for each small drop (rolled once, in this order).
const DROP_POTION := 0.008
const DROP_MAGNET := 0.004
const DROP_BOMB := 0.003
const DROP_GOLD_MAGNET := 0.004
const POTION_HEAL := 1 # half a heart
const MAX_ABILITY_LEVEL := AbilityCatalog.MAX_LEVEL
const SkillProjectileScript := preload("res://scripts/components/skill_projectile.gd")

## STAGE-01: each of the 15 campaign stages (1-based index, in
## ChapterCatalog.STAGE_NAMES order: chapter N holds stages 3N-2..3N) gets
## its own enemy mix instead of sharing one universal curve — so two stages
## read as different encounters, not just the same fight with more enemy HP.
## Stages 1-9 keep the mixes they had before the campaign was split into
## sub-chapters. Mazmorras and any stage without an entry here fall back to
## _default_archetype_mix().
const STAGE_ENEMY_MIXES := {
	1: {"CHASER": 1.0}, # 1-1 Criptas del Vacío — plain intro
	2: {"CHASER": 0.7, "FAST": 0.3}, # 1-2 Osario Olvidado — first taste of speed
	3: {"CHASER": 0.4, "FAST": 0.3, "CHARGER": 0.3}, # 1-3 Torre Olvidada — aggressive rushes
	4: {"CHASER": 0.3, "TANK": 0.5, "FAST": 0.2}, # 2-1 Cavernas Rotas — tanky bruisers
	5: {"CHASER": 0.3, "SHOOTER": 0.5, "FAST": 0.2}, # 2-2 Ruinas Verdantes — ranged ambush
	6: {"CHASER": 0.2, "FAST": 0.2, "TANK": 0.2, "SHOOTER": 0.2, "CHARGER": 0.2}, # 2-3 Pantano Negro — everything at once
	7: {"CHASER": 0.2, "FAST": 0.4, "CHARGER": 0.4}, # 3-1 Forja de Ember — relentless swarm
	8: {"TANK": 0.4, "SHOOTER": 0.4, "CHASER": 0.2}, # 3-2 Bosque Cenizo — slow, heavy-hitting siege
	9: {"FAST": 0.4, "CHARGER": 0.4, "CHASER": 0.2}, # 3-3 Fosa de Magma — pure aggression
	10: {"CHASER": 0.4, "FAST": 0.3, "TANK": 0.3}, # 4-1 Cumbre Helada — first frost, bruisers
	11: {"CHASER": 0.25, "SHOOTER": 0.4, "CHARGER": 0.35}, # 4-2 Bosque Escarchado — ranged and rushes
	12: {"CHASER": 0.15, "FAST": 0.2, "TANK": 0.2, "SHOOTER": 0.2, "CHARGER": 0.25}, # 4-3 Ruinas del Glaciar — all 5
	13: {"CHASER": 0.3, "FAST": 0.3, "SHOOTER": 0.4}, # 5-1 Glaciar Arcano — mage ambush
	14: {"TANK": 0.35, "CHARGER": 0.35, "SHOOTER": 0.3}, # 5-2 Santuario de Escarcha — heavy siege
	15: {"CHASER": 0.15, "FAST": 0.2, "TANK": 0.2, "SHOOTER": 0.2, "CHARGER": 0.25}, # 5-3 Trono de Emberfall — finale, all 5
}

## Multiplies the base spawn interval per stage (< 1.0 = enemies arrive
## faster) — the pacing half of "no diferenciarse solo por vida enemiga".
const STAGE_SPAWN_INTERVAL_MULT := {
	3: 0.85,
	7: 0.8,
	9: 0.75,
	12: 0.75,
	13: 0.8,
	14: 0.75,
	15: 0.7,
}

var player: EmberfallPlayer
var elapsed := 0.0
## Progress inside the current level, out of XP_PER_LEVEL.
var xp := 0
var level := 1
var kills := 0
var spawn_clock := 0.0
var spawn_interval := 2.2
var enemies: Array[EmberfallEnemy] = []
var orbs: Array[EmberfallXPOrb] = []
var projectiles: Array[EmberfallProjectile] = []
const PROJECTILE_GRID_CELL_SIZE := 96.0
const PROJECTILE_HIT_RADIUS := 34.0
var _projectile_enemy_grid: Dictionary = {}
var pickups: Array[EmberfallPickup] = []
var _next_elite_time := ELITE_INTERVAL_MIN
## Run stats reported to GameState.record_run() (ability unlocks).
var _chests_opened := 0
var _evolutions_done := 0
## Kills per bestiary key this run (BestiaryCatalog), saved in end_run.
var _kills_by_type := {}
## Per-hero weapon challenges (AbilityCatalog.WEAPON_CHALLENGES).
var _frozen_count := 0
var _poison_kills := 0
var _elite_kills := 0
## Equipment dropped by élites and bosses this run, as [{id, rarity}]; it is
## added to the backpack when the run ends, won or lost.
var _loot: Array = []
var _damage_taken := 0
## Seconds survived before losing more than 3 hearts (6 half-hearts).
var _clean_time := 0.0
const CLEAN_RUN_MAX_LOSS := 6
var _run_reported := false
var _revives_left := 0
var _events_fired: Array[int] = []
## Owned actives and passives, id -> level (see AbilityCatalog). Insertion
## order is pick order, which the build bar shows as-is.
var skills: Dictionary = {}
var passives: Dictionary = {}
## Actives that already evolved (their id stays in `skills`).
var evolved: Array[String] = []
## Options removed from this run with "Descartar".
var banished: Array[String] = []
var pending_levels := 0
var rerolls := 2
var banishes := 2
var skill_timers := {}
var boss: EmberfallEnemy
var boss_spawned := false
var current_level_up_options: Array[String] = []
var _orbital_wave: EmberfallOrbitalWave
var _fire_aura: EmberfallPersistentAura
var _perpetual_winter: EmberfallFrostZone
var _familiars: Array[EmberfallSpectralFamiliar] = []
var aegis_charges := 0
## Hits the hero's own shield still absorbs (CharacterData.start_shield). It
## doesn't recharge.
var hero_shield := 0
const HERO_SHIELD_MAX := 3
var _aegis_bubble: EmberfallAegisBubble
var _aegis_clock := 0.0
var _cataclysm_clock := 0.0
## Set by _apply_damage so callers (Guadaña del Vacío) know if the hit crit.
var _last_hit_crit := false

## Infinite map: the floor is one repeating sprite that follows the player,
## snapped to the tile so the pattern never slides. Decor is generated per
## chunk around the player (same chunk, same decor) and dropped behind.
## Each chapter's tile, flat color under it and decor folder come from
## ChapterCatalog. Every tile tiles on its own edges (no mirroring).
const FLOOR_TILE_WORLD := 420.0 # on-screen height of one tile
const FLOOR_VIEW_HALF := Vector2(700.0, 900.0) # covers a 390x844 screen plus shake and margin
const FLOOR_SHADE := Color(0.82, 0.82, 0.86)
## Decor is every PNG in assets/mundo/decorados/capN/, so variants like
## roca_2 or roca_llameante just work. Solid props block the player and
## enemies (matched by the start of the file name, so roca_llameante counts
## as roca); the radius is a share of the drawn size, at the base of the
## prop. Flat or open ones (huesos, circulo_runico, fragmentos_hielo,
## arbusto_congelado, arco_ruinas) are walked over.
const DECOR_SOLID := {
	"pilar": 0.26, "calaveras": 0.3, "cristal": 0.3, "lapida": 0.28, "brasero": 0.28, "roca": 0.36,
	"obelisco": 0.26, "tronco": 0.22,
}
## A chapter without its own props borrows these neutral ones from chapter 1.
const DECOR_FALLBACK := {2: ["roca", "cristal", "huesos", "circulo_runico"], 3: ["roca", "huesos", "calaveras", "circulo_runico"]}
const DECOR_DIR := "res://assets/mundo/decorados/cap%d/"
const DECOR_CHUNK := 700.0
const DECOR_PER_CHUNK := 5
const DECOR_SIZE := 54.0
## Regular enemies left this far behind are moved back in front of the player.
const ENEMY_RECYCLE_DISTANCE := 950.0

var _floor_bg: ColorRect
var _floor_sprite: Sprite2D
var _floor_period := Vector2.ZERO
var _decor_textures: Array = [] # [name, Texture2D]
var _decor_chunks := {} # Vector2i -> Array[Sprite2D]
var _chapter := 1
## Daily dungeons: a small closed map (null on the endless campaign field).
var _arena: EmberfallDungeonArena

func _build_biome_background() -> void:
	_chapter = int(GameState.current_stage_context.get("chapter", 1))
	_floor_bg = ColorRect.new()
	_floor_bg.color = ChapterCatalog.tint(_chapter)
	_floor_bg.size = FLOOR_VIEW_HALF * 2.0
	_floor_bg.z_index = -100
	_floor_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_floor_bg)
	var floor_path := ChapterCatalog.floor_path(_chapter)
	if ResourceLoader.exists(floor_path):
		var tile := load(floor_path) as Texture2D
		_floor_sprite = Sprite2D.new()
		_floor_sprite.texture = tile
		_floor_sprite.centered = false
		_floor_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_floor_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var k := FLOOR_TILE_WORLD / float(tile.get_height())
		_floor_sprite.scale = Vector2(k, k)
		# One full period of the pattern, in world units.
		_floor_period = tile.get_size() * k
		var cells := (FLOOR_VIEW_HALF * 2.0 / _floor_period).ceil() + Vector2.ONE
		_floor_sprite.region_enabled = true
		_floor_sprite.region_rect = Rect2(Vector2.ZERO, cells * _floor_period / k)
		_floor_sprite.modulate = FLOOR_SHADE
		_floor_sprite.z_index = -99
		add_child(_floor_sprite)
	if ChapterCatalog.arena_style(_chapter) != "":
		_arena = EmberfallDungeonArena.new()
		_arena.setup(self, _chapter)
		add_child(_arena)
	else:
		_decor_textures = _load_decor_textures(_chapter)
	_follow_floor(Vector2.ZERO)

func arena() -> EmberfallDungeonArena:
	return _arena

## Called every frame: keeps the floor under the camera and decor around it.
func _follow_floor(center: Vector2) -> void:
	if _floor_bg:
		_floor_bg.position = center - FLOOR_VIEW_HALF
	if _floor_sprite and _floor_period != Vector2.ZERO:
		var corner := center - FLOOR_VIEW_HALF
		_floor_sprite.position = (corner / _floor_period).floor() * _floor_period
	_update_decor_chunks(center)

func _load_decor_textures(chapter: int) -> Array:
	var found: Array = []
	var folder := ChapterCatalog.decor_dir(chapter)
	if DirAccess.dir_exists_absolute(folder):
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension().to_lower() == "png":
				found.append([_decor_kind(file.get_basename()), load(folder + file)])
	if found.is_empty():
		for decor_name: String in DECOR_FALLBACK.get(chapter, []):
			var path := (DECOR_DIR % 1) + decor_name + ".png"
			if ResourceLoader.exists(path):
				found.append([decor_name, load(path)])
	return found

## "roca_llameante" -> "roca": the solid kind a decor file belongs to, or
## its own name when it isn't solid.
func _decor_kind(file_stem: String) -> String:
	for kind: String in DECOR_SOLID.keys():
		if file_stem.begins_with(kind):
			return kind
	return file_stem

func _update_decor_chunks(center: Vector2) -> void:
	if _decor_textures.is_empty():
		return
	var here := Vector2i((center / DECOR_CHUNK).floor())
	var wanted := {}
	for dx in range(-1, 2):
		for dy in range(-2, 3):
			wanted[here + Vector2i(dx, dy)] = true
	for chunk: Vector2i in _decor_chunks.keys():
		if not wanted.has(chunk):
			for prop: Node2D in _decor_chunks[chunk]:
				if is_instance_valid(prop):
					prop.queue_free()
			_decor_chunks.erase(chunk)
	for chunk: Vector2i in wanted.keys():
		if not _decor_chunks.has(chunk):
			_decor_chunks[chunk] = _spawn_decor_chunk(chunk)

## Same chunk always gets the same decor (seeded by chunk and chapter).
func _spawn_decor_chunk(chunk: Vector2i) -> Array[Node2D]:
	var made: Array[Node2D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(chunk.x, chunk.y, _chapter))
	for i in DECOR_PER_CHUNK:
		var at := (Vector2(chunk) + Vector2(rng.randf(), rng.randf())) * DECOR_CHUNK
		var pick: Array = _decor_textures[rng.randi() % _decor_textures.size()]
		var size := DECOR_SIZE * rng.randf_range(0.8, 1.15)
		var flip := rng.randf() < 0.5
		if at.length() < 160.0:
			continue # keep the starting spot clear
		made.append_array(place_decor(at, str(pick[0]), pick[1], size, flip))
	return made

## One prop: its picture (longest side `size`) and, for a solid kind, a
## circle at its base that the hero and enemies bump into.
func place_decor(at: Vector2, decor_name: String, tex: Texture2D, size: float, flip: bool) -> Array[Node2D]:
	var made: Array[Node2D] = []
	var decor := Sprite2D.new()
	decor.texture = tex
	decor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k := size / float(maxi(tex.get_width(), tex.get_height()))
	decor.scale = Vector2(k * (-1.0 if flip else 1.0), k)
	decor.position = at
	decor.modulate = Color(0.78, 0.78, 0.84)
	decor.z_index = -98
	add_child(decor)
	made.append(decor)
	if DECOR_SOLID.has(decor_name):
		var drawn := tex.get_size() * absf(k)
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = maxf(drawn.x, drawn.y) * float(DECOR_SOLID[decor_name])
		shape.shape = circle
		body.add_child(shape)
		# At the base of the prop, where it meets the floor.
		body.position = at + Vector2(0, drawn.y * 0.5 - circle.radius * 0.8)
		add_child(body)
		made.append(body)
	return made

## Infinite map: regular enemies the player outran reappear ahead of them
## instead of trailing forever off-screen. Bosses, élites and the mini-boss
## stay put (the player is meant to deal with them).
func _recycle_far_enemies() -> void:
	if _arena != null:
		return # a closed map: nobody gets left behind
	var heading: Vector2 = player.velocity.normalized() if player.velocity.length() > 10.0 else Vector2.from_angle(randf() * TAU)
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead or enemy.is_boss or enemy.elite_tier > 0:
			continue
		if enemy.global_position.distance_to(player.global_position) > ENEMY_RECYCLE_DISTANCE:
			enemy.global_position = player.global_position + heading.rotated(randf_range(-0.9, 0.9)) * 540.0

## Equipped item stats, read once per run (EquipmentCatalog.STATS units).
var _equip := {}
## 4-piece set effects and legendary effects equipped, as {id: true}.
var _effects := {}
## "Cada 10 s, tu próximo golpe hace el doble de daño" (legendary).
var _empower_clock := 0.0
var _empowered := false

func _eq(stat: String) -> float:
	return float(_equip.get(stat, 0.0))

## RUN-RESUME: MainLayout sets this before add_child() to continue a saved
## run (GameState.active_run) instead of starting a new one.
var restore_snapshot: Dictionary = {}
## Permanent upgrade levels frozen when the run started: buying upgrades in
## the menu while a run is pending must not make the resumed run stronger.
var _run_upgrades := {}
## Game-time seconds between periodic snapshots (pause, level-up, focus loss
## and leaving to the menu also save).
const RUN_AUTOSAVE_INTERVAL := 20.0
var _autosave_clock := 0.0
## Set once the run was stored and handed back to the menu ("Salir").
var _suspended := false

func _ready() -> void:
	var restoring := not restore_snapshot.is_empty()
	if restoring:
		var saved_world := RunSnapshot.dict(restore_snapshot.get("world"))
		_equip = RunSnapshot.float_map(saved_world.get("equip"))
		for id in RunSnapshot.strings(saved_world.get("effects")):
			_effects[id] = true
		_run_upgrades = RunSnapshot.int_map(saved_world.get("upgrades"))
	else:
		_equip = GameState.equipment_totals()
		_effects = GameState.equipped_effects()
		_capture_upgrades()
		GameState.change_screen("playing")
	GameState.set_boss_encounter(false)
	_build_biome_background()
	add_child(EmberfallAreaLayer.new())
	player = EmberfallPlayer.new()
	player.position = Vector2.ZERO
	player.setup(self)
	player.died.connect(_on_player_died)
	add_child(player)
	if _arena != null:
		player.set_camera_bounds(_arena.camera_rect())
	# Built now rather than on the first hit, where it would cause a hitch.
	EmberfallShape.atlas()
	sparks = EmberfallSparks.new()
	add_child(sparks)
	ground_sparks = EmberfallSparks.new()
	ground_sparks.z_index = -1
	add_child(ground_sparks)
	_setup_lighting()
	if ChapterCatalog.weather(_chapter) == "snow":
		# Own layer that follows the camera: the ambient CanvasModulate would
		# otherwise darken the flakes into the floor.
		var weather := CanvasLayer.new()
		weather.layer = 1
		weather.follow_viewport_enabled = true
		weather.add_child(preload("res://scripts/components/snowfall.gd").new())
		add_child(weather)
	if restoring:
		_restore(restore_snapshot)
	else:
		rerolls = 2 + _up("reroll")
		banishes = 2 + _up("banish")
		_revives_left = _up("revival")
		_gold_at_start = GameState.gold
		var hero := GameState.get_character_data(GameState.selected_character_id)
		hero_shield = clampi(hero.start_shield, 0, HERO_SHIELD_MAX) if hero != null else 0
		_grant_hero_weapon()
		for i in 4:
			spawn_enemy()
	GameState.set_run_snapshot_provider(capture_snapshot)
	if not restoring:
		# The run exists on disk from its first second: closing the app right
		# away still leaves it resumable (energy was already paid).
		GameState.save()

func _capture_upgrades() -> void:
	_run_upgrades = {}
	for id in UpgradeCatalog.LEGACY_IDS:
		_run_upgrades[str(id)] = GameState.get_upgrade_level(str(id))
	for entry in UpgradeCatalog.UPGRADES:
		_run_upgrades[str(entry["id"])] = GameState.get_upgrade_level(str(entry["id"]))

## Dim arena with a few warm lights (hero, élites, boss), so the
## violet/teal palette glows. Kept to a handful of lights: the Compatibility
## renderer pays an extra pass per light on everything it touches.
const LIGHTING_ENABLED := true
const AMBIENT := Color(0.5, 0.46, 0.66)
static var _light_texture: GradientTexture2D

func _setup_lighting() -> void:
	if not LIGHTING_ENABLED:
		return
	var ambient := CanvasModulate.new()
	ambient.color = AMBIENT
	add_child(ambient)
	player.add_child(make_light(330.0, Color(1.0, 0.92, 0.82), 0.9))

static func make_light(radius: float, color: Color, energy: float) -> PointLight2D:
	if _light_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.55))
		_light_texture = GradientTexture2D.new()
		_light_texture.gradient = gradient
		_light_texture.fill = GradientTexture2D.FILL_RADIAL
		_light_texture.fill_from = Vector2(0.5, 0.5)
		_light_texture.fill_to = Vector2(1.0, 0.5)
		_light_texture.width = 256
		_light_texture.height = 256
	var light := PointLight2D.new()
	light.texture = _light_texture
	light.texture_scale = radius / 128.0
	light.color = color
	light.energy = energy
	light.blend_mode = Light2D.BLEND_MODE_ADD
	return light

## Each hero starts with only their own weapon (their basic attack) at
## level 1; everything else comes from level-ups.
func _grant_hero_weapon() -> void:
	skills[own_weapon_id()] = 1
	_refresh_powers()

func own_weapon_id() -> String:
	return AbilityCatalog.weapon_id(GameState.selected_character_id)

func _physics_process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_rebuild_projectile_enemy_grid()
	view_rect = (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(VIEW_MARGIN)
	elapsed += delta * clock_speed()
	_autosave_clock += delta
	if _autosave_clock >= RUN_AUTOSAVE_INTERVAL:
		_autosave_clock = 0.0
		GameState.save_in_background()
	if _damage_taken <= CLEAN_RUN_MAX_LOSS:
		_clean_time = elapsed
	if not boss_spawned and elapsed >= _boss_time():
		spawn_boss()
	_tick_events()
	for pickup in pickups.duplicate():
		if is_instance_valid(pickup) and pickup.tick(player, delta):
			_collect_pickup(pickup)
	spawn_clock += delta
	if spawn_clock >= spawn_interval * _stage_spawn_interval_mult():
		spawn_clock = 0.0
		spawn_enemy()
		if elapsed > 60.0:
			spawn_enemy()
		# The ramp follows the run clock (an hourglass ramps it twice as fast).
		spawn_interval = maxf(0.55, spawn_interval * pow(0.995, clock_speed()))
	for orb in orbs:
		if is_instance_valid(orb):
			orb.tick(player, pickup_radius(), delta)
	update_powers(delta)
	_tick_empower(delta)
	_follow_floor(player.global_position)
	_recycle_clock -= delta
	if _recycle_clock <= 0.0:
		_recycle_clock = RECYCLE_INTERVAL
		_recycle_far_enemies()

## Enemies this far are well off screen, so a few checks a second are plenty.
const RECYCLE_INTERVAL := 0.25
var _recycle_clock := 0.0

## In an arena the boss makes an entrance first (EmberfallDungeonArena),
## which calls _create_boss() when it lands or comes out of its rift.
func spawn_boss() -> void:
	if _arena != null:
		if not _arena.boss_arriving():
			GameState.set_boss_encounter(true)
			_arena.boss_entrance()
		return
	_create_boss(offscreen_spawn_point(BIG_SPAWN_MARGIN_BOSS))

func _create_boss(at: Vector2) -> EmberfallBoss:
	boss_spawned = true
	GameState.set_boss_encounter(true)
	SfxPlayer.play("boss/boss_spawn.wav", false)
	boss = EmberfallBoss.new()
	boss.position = at
	boss.setup(player, (1.0 + elapsed / 90.0) * _stage_difficulty() * dungeon_difficulty(), true)
	boss.configure_variant(_boss_variant_for_chapter())
	_dress_boss(boss)
	boss.game_ref = self
	boss.tree_exiting.connect(_on_enemy_removed.bind(boss))
	if LIGHTING_ENABLED:
		boss.add_child(make_light(220.0, Color(0.55, 0.95, 0.95), 0.7))
	add_child(boss)
	enemies.append(boss)
	GameState.save()
	return boss

# --- Active abilities --------------------------------------------------------

## Fires every owned active whose own clock is due. Persistent ones
## (Lunas, Aura, Familiar, Invierno Perpetuo) live as nodes that
## _refresh_powers() keeps in sync; only their periodic extras tick here.
func update_powers(delta: float) -> void:
	for id in skills:
		skill_timers[id] = float(skill_timers.get(id, 0.0)) + delta
	var cd := cooldown_multiplier()
	_update_powers_inner(delta, cd)
	damage_source = "basic"

func _update_powers_inner(delta: float, cd: float) -> void:
	_tick_weapon_bursts(delta)
	for id: String in skills:
		if AbilityCatalog.is_weapon(id):
			_tick_weapon(id)
	if skills.has("daggers"):
		var interval := (DAGGER_EVO_INTERVAL if is_evolved("daggers") else 1.1) * cd
		if _due("daggers", interval):
			_fire_daggers(skill_level("daggers"))
	if skills.has("fire") and _due("fire", FIRE_TICK_INTERVAL * cd):
		_tick_fire_aura(skill_level("fire"), delta)
	if skills.has("chain"):
		if _due("chain", STORM_INTERVAL * cd):
			_start_storm(skill_level("chain"), STORM_INTERVAL * cd)
		_tick_storm(delta)
	if skills.has("poison_bomb") and _due("poison_bomb", 4.0 * cd):
		for i in poison_bomb_count(skill_level("poison_bomb")):
			_trigger_poison_bomb(skill_level("poison_bomb"))
	if skills.has("blizzard") and not is_evolved("blizzard") and _due("blizzard", 3.0 * cd):
		_trigger_blizzard(skill_level("blizzard"))
	if skills.has("boomerang") and _due("boomerang", boomerang_interval(skill_level("boomerang")) * cd):
		_fire_boomerang(skill_level("boomerang"))
	if skills.has("slash"):
		if _due("slash", SLASH_INTERVAL * cd):
			_trigger_slash(skill_level("slash"))
			if skill_level("slash") >= 5:
				_slash_echo = SLASH_ECHO_DELAY
		if _slash_echo > 0.0:
			_slash_echo -= delta
			if _slash_echo <= 0.0:
				_trigger_slash(skill_level("slash"), SLASH_ECHO_DAMAGE)
	if skills.has("meteor"):
		if _due("meteor", meteor_interval(skill_level("meteor")) * cd):
			_trigger_meteors(skill_level("meteor"))
		if is_evolved("meteor"):
			_cataclysm_clock += delta
			if _cataclysm_clock >= 10.0 * cd:
				_cataclysm_clock = 0.0
				_spawn_meteor(_meteor_target(), METEOR_BASE_RADIUS * 2.8 * area_multiplier(), (28 + 10 * skill_level("meteor")) * 4, CATACLYSM_TELEGRAPH, true)
	if skills.has("shard") and _due("shard", 3.0 * cd):
		_fire_shards(skill_level("shard"))
	if skills.has("aegis"):
		_tick_aegis(delta)

## True (and resets the clock) once `id` has waited `interval` seconds.
func _due(id: String, interval: float) -> bool:
	if float(skill_timers.get(id, 0.0)) < interval:
		return false
	skill_timers[id] = 0.0
	return true

func skill_level(id: String) -> int:
	return int(skills.get(id, 0))

func is_evolved(id: String) -> bool:
	return evolved.has(id)

## Tormenta de Filos: seconds between volleys (before Enfriamiento).
const DAGGER_EVO_INTERVAL := 0.85
## Tormenta de Filos: enemies each dagger goes through.
const DAGGER_EVO_PIERCE := 3
const DAGGER_SPEED := 640.0
const DAGGER_LIFETIME := 0.6

## Dagas Rúnicas: each dagger goes to a different enemy, nearest first,
## among those on screen and within the daggers' reach. Daggers left over
## (more daggers than targets) fan out ±9° around the targets in turn, so a
## lone enemy still gets the classic fan. With nobody to aim at they fly
## toward where the player faces. From level 4 each dagger pierces one enemy.
func _fire_daggers(lvl: int) -> void:
	var count := dagger_count(lvl)
	var reach := DAGGER_SPEED * proj_speed_multiplier() * DAGGER_LIFETIME
	var origin := player.global_position
	var targets: Array[EmberfallEnemy] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position != origin \
				and origin.distance_squared_to(enemy.global_position) <= reach * reach and is_on_screen(enemy.global_position):
			targets.append(enemy)
	targets.sort_custom(func(a, b): return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position))
	var aims: Array[Vector2] = []
	for target in targets.slice(0, count):
		aims.append(origin.direction_to(target.global_position))
	if aims.is_empty():
		aims.append(player.facing_direction)
	for i in count:
		# Round 0 aims straight at its target; later rounds alternate +9°, -9°, +18°...
		var fan_round := i / aims.size()
		var spread := deg_to_rad(9.0) * float((fan_round + 1) / 2) * (1.0 if fan_round % 2 == 1 else -1.0)
		var dagger := _make_skill_projectile(SkillProjectileScript.Style.DAGGER, "daggers")
		dagger.direction = aims[i % aims.size()].rotated(spread)
		dagger.speed = DAGGER_SPEED * proj_speed_multiplier()
		dagger.damage = dagger_damage(lvl)
		dagger.lifetime = DAGGER_LIFETIME
		dagger.pierce = DAGGER_EVO_PIERCE if is_evolved("daggers") else (1 if lvl >= 4 else 0)
		add_child(dagger)
	SfxPlayer.play("combat/basic_projectile.wav")

## 1, 2, 2, 3, 3 daggers for levels 1-5, plus Amplitud and the evolution.
func dagger_count(lvl: int) -> int:
	return 1 + lvl / 2 + amount_bonus() + (1 if is_evolved("daggers") else 0)

func dagger_damage(lvl: int) -> int:
	return 10 + 3 * lvl

## Aura Ígnea: not a burst on a cooldown; Enfriamiento shortens its tick.
func _tick_fire_aura(lvl: int, _delta: float) -> void:
	damage_source = "fire"
	var radius := fire_aura_radius()
	var tick_damage := int(round((4.0 + lvl * 3.0) * 0.5 * (1.5 if is_evolved("fire") else 1.0)))
	var center := fire_aura_center()
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(center) < radius:
			enemy.apply_burn(2.0 * duration_multiplier(), 2 + lvl, "fire")
			_apply_damage(enemy, tick_damage)

## Corona Solar: every CORONA_KILLS_PER_HEAL enemies that die inside the
## aura heal half a heart (Vitalidad's evolution, like Soul Eater).
const CORONA_KILLS_PER_HEAL := 25
var _corona_kills := 0

func _note_corona_kill(enemy: EmberfallEnemy) -> void:
	if not is_evolved("fire") or not is_instance_valid(player):
		return
	if enemy.global_position.distance_to(fire_aura_center()) >= fire_aura_radius():
		return
	_corona_kills += 1
	if _corona_kills < CORONA_KILLS_PER_HEAL:
		return
	_corona_kills = 0
	if player.hp < player.max_hp:
		player.heal(1)
		spawn_sparks(player.global_position + Vector2(0, -8), Color("ffd27a"), 8, 110.0)

## 15% bigger than it used to be, evolved or not.
const FIRE_AURA_SCALE := 1.15

func fire_aura_radius() -> float:
	return (FIRE_AURA_BASE_RADIUS + 18.0 + 6.0 * skill_level("fire")) * area_multiplier() * (1.4 if is_evolved("fire") else 1.0) * FIRE_AURA_SCALE

## The aura is centred on the hero's feet, not the middle of the body.
func fire_aura_center() -> Vector2:
	return player.global_position + EmberfallPlayer.FEET_OFFSET

## Cadena Eléctrica: a rain of lightning. Every STORM_INTERVAL seconds it
## rolls storm_bolts() bolts and spreads them at random over that same time;
## each one falls from the sky on a random enemy in view (or a random spot on
## screen if there is nobody), hurting and electrocuting (next hit +25%)
## everything in a small circle. Tormenta Viva: twice the bolts, wider,
## each at 70% damage.
const STORM_INTERVAL := 3.0
const STORM_SHOCK_TIME := 2.5
const STORM_EVO_RADIUS := 1.3
const STORM_EVO_DAMAGE := 0.7
## Seconds left for each bolt still to fall.
var _storm_queue: Array[float] = []

func storm_bolts(lvl: int) -> int:
	var count := 2 + lvl + amount_bonus() + bounce_bonus()
	return count * 2 if is_evolved("chain") else count

func storm_damage(lvl: int) -> int:
	return int(round((14 + 5 * lvl) * (STORM_EVO_DAMAGE if is_evolved("chain") else 1.0)))

func storm_radius(lvl: int) -> float:
	return (36.0 + 4.0 * lvl) * area_multiplier() * (STORM_EVO_RADIUS if is_evolved("chain") else 1.0)

## One bolt at a random moment of each equal slice of `window`, so the rain
## is irregular but never bunches up or leaves a long gap.
func _start_storm(lvl: int, window: float) -> void:
	var count := storm_bolts(lvl)
	for i in count:
		_storm_queue.append((float(i) + randf()) / float(count) * window)

func _tick_storm(delta: float) -> void:
	if _storm_queue.is_empty():
		return
	var waiting: Array[float] = []
	var falling := 0
	for left in _storm_queue:
		if left - delta > 0.0:
			waiting.append(left - delta)
		else:
			falling += 1
	_storm_queue = waiting
	for i in falling:
		_strike_bolt(skill_level("chain"))

func _strike_bolt(lvl: int) -> void:
	var in_view := enemies.filter(func(e): return is_instance_valid(e) and not e.dead and is_on_screen(e.global_position))
	var at: Vector2 = _random_screen_point() if in_view.is_empty() else in_view.pick_random().global_position
	damage_source = "chain"
	SfxPlayer.play("abilities/chain_lightning.wav")
	var radius := storm_radius(lvl)
	_spawn_chain_fx(at + Vector2(randf_range(-50.0, 50.0), -320.0), at)
	spawn_ring(at, AbilityCatalog.color("chain"), radius, 0.3, 4.0, true)
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.dead or at.distance_to(enemy.global_position) > radius:
			continue
		if not _apply_damage(enemy, storm_damage(lvl), true, true, "chain") and is_instance_valid(enemy) and not enemy.dead:
			enemy.apply_shock(STORM_SHOCK_TIME * duration_multiplier())

func _random_screen_point(inset: float = 40.0) -> Vector2:
	var screen := get_viewport_rect().grow(-inset)
	var point := screen.position + Vector2(randf() * screen.size.x, randf() * screen.size.y)
	return get_viewport().get_canvas_transform().affine_inverse() * point

## Ventisca: a lasting frost zone drops at a random spot near the player (not
## centered on them) and keeps chilling/damaging anything that stays inside
## it for its whole lifetime, instead of a single instant hit.
func _trigger_blizzard(lvl: int) -> void:
	var angle := randf_range(0.0, TAU)
	var pos := player.global_position + Vector2(cos(angle), sin(angle)) * randf_range(40.0, 150.0)
	SfxPlayer.play("abilities/blizzard_start.wav")
	var zone := preload("res://scripts/components/frost_zone.gd").new()
	zone.position = pos
	zone.radius = (70.0 + lvl * 6.0) * area_multiplier()
	zone.tick_damage = 6 + lvl * 2
	zone.freeze_duration = 0.6
	zone.lifetime = 7.0 * duration_multiplier()
	zone.game_ref = self
	add_child(zone)

## Frasco Tóxico: a flask visibly arcs from the player onto a nearby enemy
## (see EmberfallPoisonBombProjectile), splashes everything under it on
## landing and leaves a pool that hurts and poisons whatever stands in it.
## The poison lingers after leaving the pool and, from level 5, stacks.
## Plaga Abisal: the pools chase enemies and anything that dies poisoned
## leaves a small pool of its own (contagion).
const POISON_SEPARATION := 110.0
## Contagion pools alive at once, so a poisoned horde can't flood the floor.
const CONTAGION_POOL_CAP := 6
var _contagion_pools := 0

func _trigger_poison_bomb(lvl: int) -> void:
	var active_targets: Array[Vector2] = []
	for child in get_children():
		if child is EmberfallPoisonBombProjectile:
			active_targets.append(child.destination)
		elif child is EmberfallPoisonPool:
			active_targets.append(child.global_position)
	var separated := func(at: Vector2) -> bool:
		for target in active_targets:
			if at.distance_squared_to(target) < POISON_SEPARATION * POISON_SEPARATION:
				return false
		return true
	# Prefer an enemy within throwing range that isn't already in a pool;
	# otherwise any free spot nearby, as before.
	var candidates: Array[Vector2] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and is_on_screen(enemy.global_position) \
				and enemy.global_position.distance_to(player.global_position) <= 220.0:
			candidates.append(enemy.global_position)
	candidates.shuffle()
	var pos := Vector2.INF
	for at in candidates:
		if separated.call(at):
			pos = at
			break
	if pos == Vector2.INF:
		for attempt in 12:
			pos = player.global_position + Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(60.0, 180.0)
			if separated.call(pos):
				break
	var thrown := preload("res://scripts/components/poison_bomb_projectile.gd").new()
	thrown.launch(player.global_position, pos)
	thrown.landed.connect(_land_poison_bomb.bind(lvl))
	add_child(thrown)
	SfxPlayer.play("abilities/poison_bomb_throw.wav")

## 1 flask, 2 from level 3.
func poison_bomb_count(lvl: int) -> int:
	return 1 + (1 if lvl >= 3 else 0)

func poison_pool_radius(lvl: int) -> float:
	return (55.0 + 4.0 * lvl) * (1.15 if lvl >= 2 else 1.0) * area_multiplier()

func poison_pool_lifetime(lvl: int) -> float:
	return (4.0 + 0.5 * lvl + (1.0 if lvl >= 4 else 0.0)) * duration_multiplier()

## Both the direct hit every 0.5 s and the poison per second.
func poison_pool_tick(lvl: int) -> int:
	return int(round(1.0 + 0.6 * lvl))

func poison_bomb_impact_damage(lvl: int) -> int:
	return 12 + 4 * lvl

func _land_poison_bomb(pos: Vector2, lvl: int) -> void:
	var radius := poison_pool_radius(lvl)
	damage_source = "poison_bomb"
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(pos) < radius:
			_apply_damage(enemy, poison_bomb_impact_damage(lvl), true, true, "poison_bomb")
	_spawn_frasco_pool(pos, lvl, radius, poison_pool_lifetime(lvl), 45.0 if is_evolved("poison_bomb") else 0.0)

## A Frasco Tóxico pool: direct damage every 0.5 s plus poison that lingers
## 2 s after leaving it and stacks up to 3 times from level 5.
func _spawn_frasco_pool(pos: Vector2, lvl: int, radius: float, life: float, chase: float) -> EmberfallPoisonPool:
	SfxPlayer.play("abilities/poison_bomb_impact.wav")
	var pool := preload("res://scripts/components/poison_pool.gd").new()
	pool.position = pos
	pool.radius = radius
	pool.tick_damage = poison_pool_tick(lvl)
	pool.direct_damage = poison_pool_tick(lvl)
	pool.poison_duration = 2.0 * duration_multiplier()
	pool.stack_cap = 2 if lvl >= 5 else 1
	pool.lifetime = life
	pool.chase_speed = chase
	pool.game_ref = self
	add_child(pool)
	return pool

## Plaga Abisal's contagion: called for every enemy that dies poisoned.
func _spread_contagion(at: Vector2) -> void:
	if not is_evolved("poison_bomb") or _contagion_pools >= CONTAGION_POOL_CAP:
		return
	var lvl := skill_level("poison_bomb")
	var pool := _spawn_frasco_pool(at, lvl, poison_pool_radius(lvl) * 0.6, 2.5 * duration_multiplier(), 0.0)
	_contagion_pools += 1
	pool.tree_exiting.connect(func(): _contagion_pools -= 1)

## Peste Negra's pools (arma variante_03): plain poison, no splash.
func _spawn_poison_pool(pos: Vector2, lvl: int, source: String = "poison") -> void:
	SfxPlayer.play("abilities/poison_bomb_impact.wav")
	var pool := preload("res://scripts/components/poison_pool.gd").new()
	pool.position = pos
	pool.radius = (55.0 + lvl * 4.0) * area_multiplier()
	pool.source_id = source
	pool.tick_damage = 3 + lvl * 2
	pool.lifetime = (4.0 + lvl * 0.5) * duration_multiplier()
	pool.chase_speed = 45.0 if is_evolved("poison_bomb") else 0.0
	pool.game_ref = self
	add_child(pool)

## Hacha Bumerán: thrown at the nearest enemy (or ahead, if none), flies out
## and comes back to the player, hitting on both legs. Torbellino de Acero
## swaps that for a widening spiral around the player.
## Levels: 2 bigger axes that fly farther, 3 a second axe, 4 shorter
## cooldown, 5 +30% damage. Torbellino de Acero adds a third axe.
func boomerang_interval(lvl: int) -> float:
	return 1.7 if lvl >= 4 else 2.2

func boomerang_size(lvl: int) -> float:
	return 1.25 if lvl >= 2 else 1.0

func _fire_boomerang(lvl: int) -> void:
	var count := 1 + (1 if lvl >= 3 else 0) + (1 if is_evolved("boomerang") else 0) + amount_bonus()
	var target: EmberfallEnemy = nearest_from(enemies, player.global_position, 400.0)
	var aim := player.global_position.direction_to(target.global_position) if target else player.facing_direction
	# The spiral curves away from whoever it is aimed at, so it starts anywhere:
	# aiming it always left the same gaps.
	if is_evolved("boomerang"):
		aim = Vector2.from_angle(randf() * TAU)
	for i in count:
		var axe := _make_skill_projectile(SkillProjectileScript.Style.AXE, "boomerang")
		axe.direction = aim.rotated(TAU * float(i) / float(count))
		axe.damage = int(round((14 + 5 * lvl) * (1.3 if lvl >= 5 else 1.0)))
		axe.pierce = -1
		axe.hit_radius = 20.0 * area_multiplier() * boomerang_size(lvl)
		axe.visual_scale = area_multiplier() * boomerang_size(lvl)
		if is_evolved("boomerang"):
			axe.mode = SkillProjectileScript.Mode.SPIRAL
			axe.speed = 300.0 * proj_speed_multiplier()
			axe.lifetime = 2.6 * duration_multiplier()
			axe.rehit_interval = 0.6
		else:
			axe.mode = SkillProjectileScript.Mode.BOOMERANG
			axe.speed = 380.0 * proj_speed_multiplier()
			axe.out_distance = 220.0 * area_multiplier() * boomerang_size(lvl)
			axe.return_target = player
			axe.lifetime = 4.0
		add_child(axe)

## Tajo Sombrío: one wide horizontal cut to both sides at once, so it
## covers the player's flanks no matter where they face. Levels: 2 more
## damage, 3 a vertical cut too (a cross), 4 longer cuts, 5 the cut repeats
## 0.2 s later. Guadaña del Vacío: +15% crit chance on the cut, every kill
## bursts into nearby enemies and critical kills burst twice as wide.
const SLASH_INTERVAL := 1.5
const SLASH_ECHO_DELAY := 0.2
## The level-5 echo cut hits for this share of the damage.
const SLASH_ECHO_DAMAGE := 0.5
## Margin added to the cut's half-height so enemies whose body overlaps the
## strip (positions are at their feet) still get hit.
const SLASH_BODY_MARGIN := 20.0
const GUADANA_CRIT_BONUS := 0.15
var _slash_echo := 0.0
## Extra crit chance for the hits being applied right now (Guadaña).
var _bonus_crit := 0.0

func slash_half_width(lvl: int) -> float:
	return (80.0 + 12.0 * lvl) * (1.2 if lvl >= 4 else 1.0) * area_multiplier()

func slash_half_height(_lvl: int) -> float:
	return 40.0 * area_multiplier()

func slash_damage(lvl: int) -> int:
	return 12 + 5 * lvl + (4 if lvl >= 2 else 0)

func _trigger_slash(lvl: int, damage_share: float = 1.0) -> void:
	damage_source = "slash"
	SfxPlayer.play("combat/basic_melee.wav")
	_slash_cut(lvl, false, damage_share)
	if lvl >= 3:
		_slash_cut(lvl, true, damage_share)

func _slash_cut(lvl: int, vertical: bool, damage_share: float = 1.0) -> void:
	var half_width := slash_half_width(lvl)
	var half_height := slash_half_height(lvl)
	var hit_damage := maxi(1, int(round(slash_damage(lvl) * damage_share)))
	var evolved_slash := is_evolved("slash")
	_bonus_crit = GUADANA_CRIT_BONUS if evolved_slash else 0.0
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var offset: Vector2 = enemy.global_position - player.global_position
		var along := absf(offset.y if vertical else offset.x)
		var across := absf(offset.x if vertical else offset.y)
		if along > half_width or across > half_height + SLASH_BODY_MARGIN:
			continue
		var hit_pos: Vector2 = enemy.global_position
		var killed := _apply_damage(enemy, hit_damage, true, true, "slash")
		if killed and evolved_slash:
			_void_burst(hit_pos, int(hit_damage * 0.4), 2.0 if _last_hit_crit else 1.0)
	_bonus_crit = 0.0
	var fx := EmberfallSlashFx.new()
	fx.half_width = half_width
	fx.half_height = half_height
	fx.color = AbilityCatalog.color("slash")
	fx.evolved = evolved_slash
	fx.position = Vector2(0, -6)
	fx.rotation = PI / 2.0 if vertical else 0.0
	player.add_child(fx)

func _void_burst(at: Vector2, burst_damage: int, size: float = 1.0, source: String = "slash") -> void:
	var radius := 60.0 * area_multiplier() * size
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(at) < radius:
			_apply_damage(enemy, burst_damage, false, false, source)
	_spawn_burst_fx(at, radius, AbilityCatalog.color("slash"))

const METEOR_BASE_RADIUS := 48.0
## Seconds the arcane circle takes to form before a meteor lands: normal
## meteors (and Obús Ígneo's) 1 s, Cataclismo's giant one 3 s.
const METEOR_TELEGRAPH := 1.0
const CATACLYSM_TELEGRAPH := 3.0

## Lluvia de Meteoros: lands on enemies near the player when there are any,
## otherwise anywhere close by, always with a visible marker first.
## Levels: 2 bigger craters, 3 a second meteor, 4 shorter cooldown, 5 a
## third meteor.
func meteor_interval(lvl: int) -> float:
	return 2.8 if lvl >= 4 else 3.2

func meteor_radius(lvl: int) -> float:
	return (METEOR_BASE_RADIUS + 4.0 * lvl) * (1.2 if lvl >= 2 else 1.0) * area_multiplier()

func _trigger_meteors(lvl: int) -> void:
	var count := 1 + (lvl - 1) / 2 + amount_bonus()
	for i in count:
		_spawn_meteor(_meteor_target(), meteor_radius(lvl), 28 + 10 * lvl, METEOR_TELEGRAPH)

func _meteor_target() -> Vector2:
	var nearby := enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.global_position.distance_to(player.global_position) < 320.0)
	if not nearby.is_empty():
		return nearby.pick_random().global_position
	var angle := randf_range(0.0, TAU)
	return player.global_position + Vector2(cos(angle), sin(angle)) * randf_range(60.0, 220.0)

func _spawn_meteor(at: Vector2, radius: float, meteor_damage: int, telegraph: float, cataclysm: bool = false, source: String = "meteor") -> void:
	var meteor := EmberfallMeteorStrike.new()
	meteor.source_id = source
	meteor.game_ref = self
	meteor.position = at
	meteor.radius = radius
	meteor.damage = meteor_damage
	meteor.telegraph = telegraph
	meteor.burn_duration = 2.0 * duration_multiplier()
	meteor.cataclysm = cataclysm
	add_child(meteor)

## Safety cap only: a shard normally dies on the edge after its last bounce.
const SHARD_MAX_LIFETIME := 6.0
## Prisma Infinito stops splitting while this many shards are alive, so
## Amplitud + the evolution can't flood the screen.
const SHARD_LIVE_CAP := 24
## Share of the shard's damage for each of the two it splits off.
const PRISM_SPLIT_DAMAGE := 0.3
var _live_shards := 0

## Esquirla Errante: launched in a random direction, ricochets off the
## screen edges and dies on the edge after its last bounce, so bounces are
## its duration. Prisma Infinito splits off two short-lived shards per bounce.
func _fire_shards(lvl: int) -> void:
	for i in shard_count(lvl):
		var angle := randf_range(0.0, TAU)
		_spawn_shard(player.global_position, Vector2(cos(angle), sin(angle)), shard_damage(lvl), 1 + lvl + bounce_bonus(),
			SHARD_MAX_LIFETIME * duration_multiplier(), shard_speed(lvl), true)

## 1 shard, plus Amplitud; Prisma Infinito adds one more (like Tormenta de
## Filos adds a dagger). A second shard at plain level 5 measured ×3 damage
## over level 4 and left the evolution little to add.
func shard_count(_lvl: int) -> int:
	return 1 + (1 if is_evolved("shard") else 0) + amount_bonus()

## Prisma Infinito throws twice as many, faster, so each one hits for 65%.
func shard_damage(lvl: int) -> int:
	return int(round((12 + 5 * lvl) * (0.65 if is_evolved("shard") else 1.0)))

## +8% per level over the base 420, then Velocidad de proyectil.
func shard_speed(lvl: int) -> float:
	return 420.0 * (1.0 + 0.08 * float(lvl - 1)) * proj_speed_multiplier()

func _spawn_shard(at: Vector2, dir: Vector2, damage_value: int, bounce_count: int, life: float, speed: float, can_split: bool, source: String = "shard", pierce := -1) -> void:
	var shard := _make_skill_projectile(SkillProjectileScript.Style.SHARD, "shard")
	shard.source_id = source
	shard.global_position = at
	shard.mode = SkillProjectileScript.Mode.BOUNCE
	shard.direction = dir
	shard.speed = speed
	shard.damage = damage_value
	shard.bounces = bounce_count
	shard.lifetime = life
	shard.pierce = pierce
	shard.rehit_interval = 0.4
	shard.visual_scale = 1.0 if can_split else 0.6
	if can_split and is_evolved("shard"):
		shard.bounced.connect(_split_shard.bind(damage_value, speed))
	_live_shards += 1
	shard.tree_exiting.connect(func(): _live_shards -= 1)
	add_child(shard)

func _split_shard(at: Vector2, dir: Vector2, parent_damage: int, parent_speed: float) -> void:
	if _live_shards >= SHARD_LIVE_CAP:
		return
	for turn in [-0.6, 0.6]:
		_spawn_shard(at, dir.rotated(turn), int(parent_damage * PRISM_SPLIT_DAMAGE), 0, 0.9, parent_speed, false)

## Égida Rúnica holds up to 2 charges, Bastión up to 3.
const AEGIS_MAX_CHARGES := 2
const BASTION_MAX_CHARGES := 3

func aegis_max_charges() -> int:
	return BASTION_MAX_CHARGES if is_evolved("aegis") else AEGIS_MAX_CHARGES

## Égida Rúnica: recharges one charge at a time; player.damage() spends
## them through try_block() before any heart is lost.
func _tick_aegis(delta: float) -> void:
	if aegis_charges >= aegis_max_charges():
		_aegis_clock = 0.0
		return
	_aegis_clock += delta
	if _aegis_clock >= maxf(4.0, 12.0 - 1.5 * skill_level("aegis")) * cooldown_multiplier():
		_aegis_clock = 0.0
		aegis_charges += 1
		player.queue_redraw()

## Hits absorbed for sure right now: Égida's charges plus the hero's shield.
func shield_charges() -> int:
	return aegis_charges + hero_shield

## Called by player.damage(): Armadura's chance first, then an Égida charge
## (it recharges), then the hero's own shield. True means the hit is fully
## negated.
func try_block() -> bool:
	if randf() < armor_block_chance():
		return true
	if shield_charges() <= 0:
		return false
	var from_aegis := aegis_charges > 0
	if from_aegis:
		aegis_charges -= 1
	else:
		hero_shield -= 1
	player.queue_redraw()
	SfxPlayer.play("status/freeze_apply.wav", false)
	var shield_color := AbilityCatalog.color("aegis")
	spawn_ring(player.global_position + Vector2(0, -4), shield_color, 70.0, 0.3, 4.0)
	spawn_sparks(player.global_position + Vector2(0, -4), shield_color, 10, 220.0)
	# Bastión: the breaking shield pushes everything back with a nova.
	if from_aegis and is_evolved("aegis"):
		var radius := 110.0 * area_multiplier()
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(player.global_position) < radius:
				_apply_damage(enemy, 40 + 8 * skill_level("aegis"), true, true, "aegis")
				if is_instance_valid(enemy):
					enemy.knockback(player.global_position.direction_to(enemy.global_position) * 420.0)
		_spawn_burst_fx(player.global_position, radius, EmberfallFx.evolved_color(shield_color))
	return true

func _make_skill_projectile(style: int, id: String) -> SkillProjectileScript:
	var projectile: SkillProjectileScript = SkillProjectileScript.new()
	projectile.game_ref = self
	projectile.style = style
	projectile.color = AbilityCatalog.color(id)
	projectile.source_id = id
	projectile.evolved = is_evolved(id)
	projectile.global_position = player.projectile_origin.global_position if is_instance_valid(player.projectile_origin) else player.global_position
	return projectile

## Re-syncs every persistent ability node with the current levels, passives
## and evolutions. Called after any pick, since passives (Área, Amplitud…)
## change them too.
func _refresh_powers() -> void:
	if skills.has("orbital"):
		if not is_instance_valid(_orbital_wave):
			_orbital_wave = preload("res://scripts/components/orbital_wave.gd").new()
			_orbital_wave.game_ref = self
			_orbital_wave.player_node = player
			player.add_child(_orbital_wave)
			SfxPlayer.play("abilities/orbital.wav", false)
		var orbital_level := skill_level("orbital")
		_orbital_wave.moon_count = orbital_level + amount_bonus()
		# Eclipse Eterno doubles the moons and pairs with Fuerza (+50% damage at
		# max), so each moon hits for 70%.
		_orbital_wave.damage = int(round((6 + orbital_level * 3) * (0.7 if is_evolved("orbital") else 1.0)))
		_orbital_wave.radius_scale = area_multiplier()
		_orbital_wave.knockback_force = 260.0 if is_evolved("orbital") else 0.0
		_orbital_wave.evolved = is_evolved("orbital")
	if skills.has("fire"):
		if not is_instance_valid(_fire_aura):
			_fire_aura = preload("res://scripts/components/persistent_aura.gd").new()
			_fire_aura.position = EmberfallPlayer.FEET_OFFSET
			player.add_child(_fire_aura)
			player.move_child(_fire_aura, 0)
			SfxPlayer.play("abilities/constant_fire_start.wav", false)
		# Re-run on every pick so Área / level / Corona Solar resize the visual.
		_fire_aura.setup(fire_aura_radius(), is_evolved("fire"))
	if skills.has("blizzard") and is_evolved("blizzard") and not is_instance_valid(_perpetual_winter):
		_perpetual_winter = preload("res://scripts/components/frost_zone.gd").new()
		_perpetual_winter.radius = (70.0 + 6.0 * skill_level("blizzard")) * 1.5 * area_multiplier()
		_perpetual_winter.tick_damage = 10 + 4 * skill_level("blizzard")
		_perpetual_winter.freeze_duration = 1.2 * duration_multiplier()
		_perpetual_winter.lifetime = INF
		_perpetual_winter.game_ref = self
		_perpetual_winter.evolved = true
		player.add_child(_perpetual_winter)
		player.move_child(_perpetual_winter, 0)
	if skills.has("aegis") or hero_shield > 0:
		if not is_instance_valid(_aegis_bubble):
			_aegis_bubble = EmberfallAegisBubble.new()
			_aegis_bubble.game_ref = self
			player.add_child(_aegis_bubble)
		_aegis_bubble.evolved = is_evolved("aegis")
	if skills.has("familiar"):
		var familiar_level := skill_level("familiar")
		var wanted := 1 + (1 if familiar_level >= 3 else 0) + (1 if familiar_level >= 5 else 0) + (2 if is_evolved("familiar") else 0)
		while _familiars.size() < wanted:
			var familiar := EmberfallSpectralFamiliar.new()
			familiar.game_ref = self
			familiar.player_node = player
			familiar.global_position = player.global_position
			add_child(familiar)
			_familiars.append(familiar)
		for i in _familiars.size():
			_familiars[i].slot = i
			_familiars[i].slot_count = _familiars.size()
			_familiars[i].damage = 8 + 4 * familiar_level
			_familiars[i].evolved = is_evolved("familiar")
			# Levels: 2 shots pierce one enemy, 3 a second spirit, 4 they shoot
			# 25% faster, 5 a third spirit.
			_familiars[i].pierce = 1 if familiar_level >= 2 else 0
			_familiars[i].fire_interval = (0.6 if is_evolved("familiar") else (0.9 if familiar_level >= 4 else 1.2)) * cooldown_multiplier()

# --- Shared combat helpers ---------------------------------------------------

## Fuego Constante's frame_01/02 are a near-solid disc (unlike frame_00's
## sparse ring); the base radius keeps the aura's footprint inside the
## Lunas' orbit so the two don't fight for the same screen space.
const FIRE_AURA_BASE_RADIUS := 60.0
const FIRE_TICK_INTERVAL := 0.25

## Area burst (bomb, evolution, revive, void burst, Bastión): a filled ring
## out to the hit radius plus sparks, drawn in code like the rest of §8.
func _spawn_burst_fx(pos: Vector2, radius: float, color: Color) -> void:
	spawn_ring(pos, color, radius, 0.4, 5.0, true)
	spawn_ring(pos, Color(1, 1, 1), radius * 0.55, 0.25, 3.0)
	spawn_sparks(pos, color, clampi(int(radius / 10.0), 8, 24), 240.0)

## Basic-attack impact: the shot packs only ship "fly" frames, so this is a
## tiny procedural burst instead — separate from damage (already applied by
## the caller) and separate from the projectile itself (which may keep going
## if it pierces).
## A swarm under an evolved build lands over 100 hits at once; past this many
## flashes alive, more of them only add cost. Damage numbers and sparks still show.
const IMPACT_FLASH_CAP := 40
var _impact_flashes_alive := 0

func _spawn_impact_flash(pos: Vector2, color: Color) -> void:
	if _impact_flashes_alive >= IMPACT_FLASH_CAP:
		return
	_impact_flashes_alive += 1
	var flash := EmberfallImpactFlash.new()
	flash.position = pos
	flash.color = color
	flash.tree_exiting.connect(_on_impact_flash_gone)
	add_child(flash)

func _on_impact_flash_gone() -> void:
	_impact_flashes_alive -= 1

## A jagged bolt drawn between the two points (Cadena Eléctrica's rain and
## the weapons that chain).
func _spawn_chain_fx(from: Vector2, to: Vector2) -> void:
	var bolt := EmberfallLightning.new()
	bolt.from = from
	bolt.to = to
	var color := AbilityCatalog.color("chain")
	bolt.color = EmberfallFx.evolved_color(color) if is_evolved("chain") else color
	bolt.thick = 1.3 if is_evolved("chain") else 1.0
	add_child(bolt)

## Hit sparks shared by every ability (one node draws them all).
var sparks: EmberfallSparks
## Same, under the enemies (meteor blasts).
var ground_sparks: EmberfallSparks

func spawn_sparks(at: Vector2, color: Color, count: int, speed: float = 150.0, ground: bool = false) -> void:
	var layer := ground_sparks if ground else sparks
	if is_instance_valid(layer):
		layer.burst(at, color, count, speed)

func spawn_ring(at: Vector2, color: Color, radius: float, lifetime: float = 0.35, width: float = 5.0, fill: bool = false, ground: bool = false) -> void:
	var ring := EmberfallFxRing.new()
	ring.position = at
	ring.color = color
	ring.radius = radius
	ring.lifetime = lifetime
	ring.width = width
	ring.fill = fill
	ring.ground = ground
	add_child(ring)

## Sparks per hit for each ability; the constant ones (aura, pools, orbit)
## hit often, so they spark less.
const HIT_SPARKS := {
	"fire": 1, "orbital": 2, "poison_bomb": 1, "blizzard": 1,
}

## Applies damage to an enemy (rolling crit, consuming Electrocutado) and,
## if it dies, grants kills/loot consistently across every damage source.
## Returns true when this hit killed it.
func _apply_damage(enemy: EmberfallEnemy, amount: int, apply_multiplier: bool = true, can_crit: bool = true, source: String = "", apply_knockback: bool = true) -> bool:
	_last_hit_crit = false
	if not is_instance_valid(enemy) or enemy.dead:
		return false
	var final_amount := float(amount)
	if apply_multiplier:
		final_amount *= damage_multiplier()
	if enemy.is_boss or enemy.elite_tier > 0:
		final_amount *= boss_damage_multiplier()
	final_amount *= enemy.consume_shock()
	if _empowered:
		_empowered = false
		final_amount *= 2.0
		spawn_ring(enemy.global_position, EquipmentCatalog.RARITY_COLORS["legendary"], 46.0, 0.3, 4.0)
	if can_crit and randf() < crit_chance() + _bonus_crit:
		_last_hit_crit = true
		final_amount *= crit_multiplier()
	var dealt := int(round(final_amount))
	record_damage(source if source != "" else damage_source, mini(dealt, enemy.hp))
	spawn_damage_number(enemy.global_position, dealt, _last_hit_crit)
	var spark_source := source if source != "" else damage_source
	if AbilityCatalog.is_active(spark_source):
		var spark_color := AbilityCatalog.color(spark_source)
		if is_evolved(spark_source):
			spark_color = EmberfallFx.evolved_color(spark_color)
		spawn_sparks(enemy.global_position, spark_color, int(HIT_SPARKS.get(spark_source, 3)) + (2 if _last_hit_crit else 0))
	SfxPlayer.play_enemy_hit()
	if _last_hit_crit:
		SfxPlayer.play("combat/critical_hit.wav")
	if _last_hit_crit or enemy.is_boss:
		hit_stop(0.035 if enemy.is_boss else 0.03)
	# Most hits push away from the hero; area effects can opt out when they need to hold enemies in place.
	if apply_knockback:
		var push := HIT_PUSH * (0.35 if enemy.elite_tier > 0 or enemy.archetype == EmberfallEnemy.Archetype.TANK else 1.0)
		enemy.knockback(player.global_position.direction_to(enemy.global_position) * push)
	if enemy.damage(dealt):
		_on_enemy_killed(enemy)
		return true
	_apply_set_touch(enemy)
	return false

## Cavernas and Forja 4-piece effects: a hit may freeze or burn.
func _apply_set_touch(enemy: EmberfallEnemy) -> void:
	if _effects.has("frost_touch") and randf() < EquipmentCatalog.FROST_TOUCH_CHANCE:
		enemy.apply_freeze(EquipmentCatalog.FROST_TOUCH_TIME * duration_multiplier())
	if _effects.has("burning_touch") and randf() < EquipmentCatalog.BURN_TOUCH_CHANCE:
		enemy.apply_burn(EquipmentCatalog.BURN_TOUCH_TIME * duration_multiplier(), EquipmentCatalog.BURN_TOUCH_DAMAGE, "equipment")

## Legendary "empowered": charges every EMPOWER_INTERVAL seconds; the next
## hit spends it (see _apply_damage).
func _tick_empower(delta: float) -> void:
	if not _effects.has("empowered") or _empowered:
		return
	_empower_clock += delta
	if _empower_clock >= EquipmentCatalog.EMPOWER_INTERVAL:
		_empower_clock = 0.0
		_empowered = true
		spawn_ring(player.global_position, EquipmentCatalog.RARITY_COLORS["legendary"], 34.0, 0.35, 3.0)

## Legendary "repel_nova": taking a hit pushes nearby enemies away.
func _repel_nova() -> void:
	var at := player.global_position
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(at) < EquipmentCatalog.REPEL_RADIUS:
			enemy.knockback(at.direction_to(enemy.global_position) * 520.0)
	spawn_ring(at, EquipmentCatalog.RARITY_COLORS["legendary"], EquipmentCatalog.REPEL_RADIUS, 0.4, 6.0)

## Damage per source for the result screen's ranking. `damage_source` is
## the fallback for hits dealt synchronously inside an ability's trigger.
var damage_by_source := {}
var damage_source := "basic"
var _gold_at_start := 0

## Called by enemy.gd the first time an enemy gets frozen.
func note_frozen() -> void:
	_frozen_count += 1

## Called by player.gd with every hit that lands (half-heart units).
func note_damage_taken(amount: int) -> void:
	_damage_taken += amount
	if _effects.has("repel_nova"):
		_repel_nova()

func gold_this_run() -> int:
	return maxi(0, GameState.gold - _gold_at_start)

func record_damage(source: String, amount: int) -> void:
	if amount > 0:
		damage_by_source[source] = int(damage_by_source.get(source, 0)) + amount

const HIT_PUSH := 150.0
const HIT_STOP_COOLDOWN := 0.25
var _hit_stop_ready_at := 0
var _hit_stopped := false

## Freezes the game for a few milliseconds (crits, boss hits) so heavy hits
## land with weight. Throttled so a crit-heavy build doesn't stutter.
func hit_stop(duration: float) -> void:
	var now := Time.get_ticks_msec()
	if GameState.reduce_motion or now < _hit_stop_ready_at or _hit_stopped:
		return
	_hit_stop_ready_at = now + int(HIT_STOP_COOLDOWN * 1000.0)
	_hit_stopped = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	_hit_stopped = false
	_update_time_scale()

## Whether the hourglass was running the last time it was checked.
var _hourglass_on := false

## The hourglass (GameState.use_hourglass) makes a campaign run's clock go
## ×2 while the action keeps its normal speed. Everything tied to the clock
## comes twice as soon (difficulty, élites, hordes, boss); to keep the run
## worth the same, each regular kill pays double (XP, gold, small drops and
## kills for rewards) and the spawn rate ramps up at the clock's pace.
func _update_time_scale() -> void:
	if _hit_stopped:
		return
	var on := GameState.run_boost_seconds_left() > 0
	if _hourglass_on and not on:
		announced.emit("La runa de aceleración se agotó", GOLD)
	_hourglass_on = on
	Engine.time_scale = 1.0

## How fast the run clock goes: 2 with an hourglass running, else 1.
func clock_speed() -> float:
	return GameState.HOURGLASS_SPEED if _hourglass_on else 1.0

## Kills counted for end-of-run rewards, missions and records: a regular
## kill under the hourglass counts as two (see _update_time_scale).
var _reward_kills := 0

## Never below the real kills (kills set from elsewhere, older saves).
func reward_kills() -> int:
	return maxi(kills, _reward_kills)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	GameState.clear_run_snapshot_provider(capture_snapshot)

## Public so enemy.gd can show numbers for its own poison/burn ticks too,
## keeping every damage source visually consistent.
## Late-game swarms can produce hundreds of hits a second; past this many
## numbers on screen only crits still spawn one.
const DAMAGE_NUMBER_CAP := 45
var _damage_numbers_alive := 0

func spawn_damage_number(pos: Vector2, amount: int, is_crit: bool) -> void:
	if _damage_numbers_alive >= DAMAGE_NUMBER_CAP and not is_crit:
		return
	_damage_numbers_alive += 1
	var number := preload("res://scripts/components/damage_number.gd").new()
	number.tree_exiting.connect(func(): _damage_numbers_alive -= 1)
	number.position = pos + Vector2(randf_range(-10.0, 10.0), -10.0)
	number.amount = amount
	number.is_crit = is_crit
	add_child(number)

func nearest_from(pool: Array, origin: Vector2, max_distance: float = INF) -> EmberfallEnemy:
	var result: EmberfallEnemy
	var best := INF
	var max_distance_squared := max_distance * max_distance
	for enemy in pool:
		if is_instance_valid(enemy) and not enemy.dead:
			var distance := origin.distance_squared_to(enemy.global_position)
			if distance < best and distance <= max_distance_squared:
				best = distance
				result = enemy
	return result

# --- Enemies and stages -------------------------------------------------------

## Always a plain chase for the first minute regardless of stage, so the
## opening moments of any encounter stay simple and readable — then the
## stage's own mix (or the generic fallback curve) takes over.
func _pick_archetype() -> int:
	if elapsed < 60.0:
		return EmberfallEnemy.Archetype.CHASER
	var stage_index := int(GameState.current_stage_context.get("index", 0))
	var stage_type := str(GameState.current_stage_context.get("type", ""))
	var mix: Dictionary = STAGE_ENEMY_MIXES.get(stage_index, {}) if stage_type == "stage" else {}
	if mix.is_empty():
		mix = _default_archetype_mix()
	return _weighted_archetype_pick(mix)

## Used for mazmorras and any stage not (yet) listed in STAGE_ENEMY_MIXES.
func _default_archetype_mix() -> Dictionary:
	if elapsed < 180.0:
		return {"CHASER": 0.6, "FAST": 0.25, "CHARGER": 0.15}
	elif elapsed < 360.0:
		return {"CHASER": 0.4, "FAST": 0.2, "TANK": 0.2, "CHARGER": 0.2}
	return {"CHASER": 0.25, "FAST": 0.2, "TANK": 0.2, "SHOOTER": 0.2, "CHARGER": 0.15}

func _weighted_archetype_pick(mix: Dictionary) -> int:
	var roll := randf()
	var acc := 0.0
	for key in mix:
		acc += float(mix[key])
		if roll < acc:
			return EmberfallEnemy.Archetype[key]
	return EmberfallEnemy.Archetype.CHASER

func _dungeon_modifier() -> String:
	if str(GameState.current_stage_context.get("type", "")) != "dungeon":
		return ""
	return str(GameState.current_stage_context.get("modifier", ""))

func _stage_spawn_interval_mult() -> float:
	if _dungeon_modifier() == "swarm":
		return 0.7
	if _dungeon_modifier() == "reckoning":
		return 0.8 if elapsed >= 600.0 else 1.0
	if str(GameState.current_stage_context.get("type", "")) != "stage":
		return 1.0
	var stage_index := int(GameState.current_stage_context.get("index", 0))
	return float(STAGE_SPAWN_INTERVAL_MULT.get(stage_index, 1.0))

func _difficulty_multiplier() -> float:
	return (1.3 if _dungeon_modifier() == "hardened" else 1.0) * _stage_difficulty() * dungeon_difficulty()

## -- Daily dungeons (GameState.is_daily_dungeon): level 1-6, loot by kind --

## This run's daily-dungeon level, 0 outside one.
func dungeon_level() -> int:
	if not GameState.is_daily_dungeon(GameState.current_stage_context):
		return 0
	return clampi(int(GameState.current_stage_context.get("dungeon_level", 1)), 1, GameState.DUNGEON_MAX_LEVEL)

## Enemy health and damage factor from the dungeon level (1.0 elsewhere).
func dungeon_difficulty() -> float:
	return GameState.dungeon_difficulty_multiplier(dungeon_level()) if dungeon_level() > 0 else 1.0

## "gold", "gems" or "" — what this dungeon pays out on the ground.
func dungeon_loot() -> String:
	return str(GameState.current_stage_context.get("loot", "")) if dungeon_level() > 0 else ""

## What one coin is worth: x15 (by the level) in a gold dungeon, else 1.
func dungeon_gold_multiplier() -> float:
	if dungeon_loot() != "gold":
		return 1.0
	return float(GameState.current_stage_context.get("gold_coin_mult", 15)) * GameState.dungeon_loot_multiplier(dungeon_level())

## Gems one drop is worth before the level, and the most a gem dungeon run
## gives (both grow with the level's loot multiplier).
const DUNGEON_GEMS_PER_DROP := 3.0
func dungeon_gem_cap() -> int:
	if dungeon_loot() != "gems":
		return 0
	return int(round(float(GameState.current_stage_context.get("gem_cap", 100)) * GameState.dungeon_loot_multiplier(dungeon_level())))

## Damage that reaches the hero: the dungeon level adds its share, as whole
## half-hearts plus a chance of one more, so the average matches exactly.
func incoming_damage(amount: int) -> int:
	var scaled := amount * dungeon_difficulty()
	var whole := int(floorf(scaled + 0.0001))
	return whole + (1 if randf() < scaled - whole else 0)

## Gems dropped so far this run (never past dungeon_gem_cap()), gems picked
## up, and the fraction of a gem still owed to the next drop.
var _dungeon_gems_dropped := 0
var _dungeon_gems := 0
var _gem_drop_fraction := 0.0

func dungeon_gems_this_run() -> int:
	return _dungeon_gems

## Gold on the ground, or gems instead in a gem dungeon (until its cap).
func _drop_coins(at: Vector2, amount: int) -> void:
	if dungeon_loot() != "gems":
		spawn_gold(at, amount)
		return
	_gem_drop_fraction += DUNGEON_GEMS_PER_DROP * GameState.dungeon_loot_multiplier(dungeon_level())
	var whole := mini(int(floorf(_gem_drop_fraction + 0.0001)), dungeon_gem_cap() - _dungeon_gems_dropped)
	_gem_drop_fraction = maxf(0.0, _gem_drop_fraction - floorf(_gem_drop_fraction + 0.0001))
	if whole <= 0:
		spawn_xp(at)
		return
	_dungeon_gems_dropped += whole
	_spawn_orb(at, whole, false, 0, true)

func _collect_dungeon_gems(amount: int) -> void:
	_dungeon_gems += amount
	GameState.add_gems(amount)

## Campaign base strength by chapter and sub-chapter (ChapterCatalog);
## dungeons are tuned by their own modifier and stay at 1.0.
func _stage_difficulty() -> float:
	if str(GameState.current_stage_context.get("type", "")) != "stage":
		return 1.0
	return ChapterCatalog.stage_difficulty(int(GameState.current_stage_context.get("index", 1)))

## Daily dungeons are short: their boss comes at 5:00 instead of 15:00.
const DAILY_DUNGEON_BOSS_TIME := 300.0

func _boss_time() -> float:
	return DAILY_DUNGEON_BOSS_TIME if dungeon_level() > 0 else BOSS_TIME

## A dungeon theme's own boss picture (ChapterCatalog.boss_art).
func _dress_boss(which: EmberfallBoss) -> void:
	var path := ChapterCatalog.boss_art(int(GameState.current_stage_context.get("chapter", 1)))
	if path != "" and ResourceLoader.exists(path):
		which.use_art(load(path) as Texture2D)
	var own_name := ChapterCatalog.boss_name(int(GameState.current_stage_context.get("chapter", 1)))
	if own_name != "":
		which.display_name = own_name

## Stages and dungeons alike carry a real "chapter" (1-5, see
## HomeScreen/DungeonSelectionScreen); ChapterCatalog says which boss
## variant waits at the end of it.
func _boss_variant_for_chapter() -> int:
	var variant_name := ChapterCatalog.boss_variant_name(int(GameState.current_stage_context.get("chapter", 1)))
	return int(EmberfallBoss.Variant.get(variant_name, EmberfallBoss.Variant.STANDARD))

func spawn_enemy() -> void:
	if _arena != null:
		_arena.summon(_pick_archetype())
		return
	var angle := randf_range(0.0, TAU)
	_spawn_enemy_at(player.position + Vector2(cos(angle), sin(angle)) * 540.0, _pick_archetype())

func _spawn_enemy_at(at: Vector2, archetype: int, elite_tier: int = 0) -> EmberfallEnemy:
	var enemy := EmberfallEnemy.new()
	enemy.position = at
	enemy.setup(player, (1.0 + elapsed / 90.0) * _difficulty_multiplier(), false, archetype)
	if elite_tier > 0:
		enemy.make_elite(elite_tier)
		if LIGHTING_ENABLED:
			enemy.add_child(make_light(150.0, Color("e8b84a") if elite_tier == 1 else Color("b07cff"), 0.6))
	enemy.game_ref = self
	enemy.tree_exiting.connect(_on_enemy_removed.bind(enemy))
	add_child(enemy)
	enemies.append(enemy)
	return enemy

# --- Élites, wave events and special drops -------------------------------------

func _tick_events() -> void:
	if boss_spawned or (_arena != null and _arena.boss_arriving()):
		return
	if elapsed >= _next_elite_time:
		_next_elite_time = elapsed + randf_range(ELITE_INTERVAL_MIN, ELITE_INTERVAL_MAX)
		spawn_elite(1)
	for i in WAVE_EVENTS.size():
		if i in _events_fired or elapsed < float(WAVE_EVENTS[i]["time"]):
			continue
		_events_fired.append(i)
		run_wave_event(str(WAVE_EVENTS[i]["type"]))

## How far past the visible edge (world px) élites and bosses appear: out of
## sight, but close enough to reach the player within a few seconds.
const BIG_SPAWN_MARGIN := 70.0
const BIG_SPAWN_MARGIN_BOSS := 110.0

## A point just outside the camera's view, in a random direction from the
## player. Measured against the real visible rect (zoom, aspect ratio), so on
## a tall phone the side spawns are as close as the top/bottom ones.
func offscreen_spawn_point(margin: float) -> Vector2:
	# Growing the view by the margin keeps the point `margin` past the edge it
	# crosses, diagonals included.
	var view := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(margin)
	var dir := Vector2.from_angle(randf_range(0.0, TAU))
	var from := player.position
	var reach := INF
	if absf(dir.x) > 0.001:
		reach = minf(reach, ((view.end.x - from.x) if dir.x > 0.0 else (from.x - view.position.x)) / absf(dir.x))
	if absf(dir.y) > 0.001:
		reach = minf(reach, ((view.end.y - from.y) if dir.y > 0.0 else (from.y - view.position.y)) / absf(dir.y))
	if not is_finite(reach) or reach < 200.0:
		reach = 400.0
	return from + dir * reach

func spawn_elite(tier: int) -> void:
	var archetype: int = EmberfallEnemy.Archetype.TANK if tier >= 2 else _pick_archetype()
	if _arena != null:
		_arena.summon(archetype, tier)
	else:
		_spawn_enemy_at(offscreen_spawn_point(BIG_SPAWN_MARGIN), archetype, tier)
	if tier >= 2:
		announced.emit("¡Se acerca un mini-jefe!", VIOLET)
		SfxPlayer.play("boss/boss_spawn.wav", false)
	else:
		announced.emit("¡Apareció un élite!", GOLD)

func run_wave_event(kind: String) -> void:
	var chapter := int(GameState.current_stage_context.get("chapter", 1))
	match kind:
		"ring":
			announced.emit("¡Horda!", DANGER)
			var count := 14 + chapter * 2
			if _arena != null:
				for i in 14 + mini(chapter, 5) * 2:
					_arena.summon(EmberfallEnemy.Archetype.CHASER)
				return
			var offset := randf() * TAU
			for i in count:
				var at := player.position + Vector2.from_angle(offset + TAU * i / count) * 380.0
				_spawn_enemy_at(at, EmberfallEnemy.Archetype.CHASER)
		"swarm":
			announced.emit("¡Enjambre!", DANGER)
			if _arena != null:
				for i in 10 + mini(chapter, 5) * 2:
					_arena.summon(EmberfallEnemy.Archetype.FAST)
				return
			var from := Vector2.from_angle(randf() * TAU)
			var across := from.orthogonal()
			for i in 10 + chapter * 2:
				var at := player.position + from * 480.0 + across * (i - 5) * 38.0
				_spawn_enemy_at(at, EmberfallEnemy.Archetype.FAST)
		"miniboss":
			spawn_elite(2)

func spawn_pickup(at: Vector2, kind: int) -> void:
	var pickup := EmberfallPickup.new()
	pickup.position = at
	pickup.setup(kind)
	# A freed object can't be erased from a typed array, so leave it on the way
	# out: a drop that faded used to stay listed and log errors every frame.
	pickup.tree_exiting.connect(_on_pickup_removed.bind(pickup))
	add_child(pickup)
	pickups.append(pickup)

func _roll_small_drop(at: Vector2, chances := 1) -> void:
	var roll := randf() / (luck_multiplier() * maxi(1, chances))
	if roll < DROP_POTION:
		spawn_pickup(at, EmberfallPickup.Kind.POTION)
	elif roll < DROP_POTION + DROP_MAGNET:
		spawn_pickup(at, EmberfallPickup.Kind.MAGNET)
	elif roll < DROP_POTION + DROP_MAGNET + DROP_BOMB:
		spawn_pickup(at, EmberfallPickup.Kind.BOMB)
	elif roll < DROP_POTION + DROP_MAGNET + DROP_BOMB + DROP_GOLD_MAGNET:
		spawn_pickup(at, EmberfallPickup.Kind.GOLD_MAGNET)

## Pulls every coin (gold) or every XP gem on the map to the player.
func _magnetize_orbs(gold: bool) -> void:
	for orb in orbs:
		if is_instance_valid(orb) and (orb.is_gold or orb.is_gems) == gold:
			orb.magnetized = true

func _collect_pickup(pickup: EmberfallPickup) -> void:
	pickups.erase(pickup)
	var at := pickup.global_position
	match pickup.kind:
		EmberfallPickup.Kind.CHEST:
			_open_chest(false)
		EmberfallPickup.Kind.EPIC_CHEST:
			_open_chest(true)
		EmberfallPickup.Kind.POTION:
			player.heal(POTION_HEAL)
			SfxPlayer.play("progression/power_selected.wav", false)
		EmberfallPickup.Kind.MAGNET:
			_magnetize_orbs(false)
			SfxPlayer.play("economy/pickup_xp.wav", false)
		EmberfallPickup.Kind.GOLD_MAGNET:
			_magnetize_orbs(true)
			SfxPlayer.play("economy/pickup_gold.wav", false)
		EmberfallPickup.Kind.BOMB:
			_detonate_bomb(at)
	pickup.queue_free()

## What élite and mini-boss chests give: stats for the rest of the run, in
## percentage points. An epic chest gives EPIC_BONUS_SCALE times as much.
const CHEST_BONUSES := {
	"damage": {"label": "Daño", "value": 4.0, "color": Color("ff8a6a")},
	"move_speed": {"label": "Velocidad de movimiento", "value": 3.0, "color": Color("8ff0a8")},
	"attack_speed": {"label": "Velocidad de ataque", "value": 3.0, "color": Color("ffb84d")},
	"crit_damage": {"label": "Daño crítico", "value": 10.0, "color": Color("ff6f91")},
	"crit_chance": {"label": "Probabilidad de crítico", "value": 3.0, "color": Color("ffe06a")},
	"armor": {"label": "Armadura", "value": 3.0, "color": Color("9fc4ff")},
	"area": {"label": "Área", "value": 4.0, "color": Color("c99bff")},
	"gold": {"label": "Ganancia de oro", "value": 10.0, "color": Color("ffd23a")},
	"xp": {"label": "Ganancia de experiencia", "value": 5.0, "color": Color("6be0ff")},
	"pickup": {"label": "Área de recolección", "value": 10.0, "color": Color("7ff5c8")},
}
const CHEST_BONUS_COUNT := 2
const EPIC_BONUS_SCALE := 2.0
## Totals from the chests opened this run: {bonus id: percentage points}.
var run_bonuses: Dictionary = {}

func _bonus(id: String) -> float:
	return float(run_bonuses.get(id, 0.0)) / 100.0

## Chest: two different random bonuses and some gold, never abilities; a text
## floating over the hero says what came out.
func _open_chest(epic: bool) -> void:
	SfxPlayer.play("economy/chest_open.wav", false)
	var ids: Array = CHEST_BONUSES.keys()
	ids.shuffle()
	var lines: Array = []
	for id: String in ids.slice(0, CHEST_BONUS_COUNT):
		var info: Dictionary = CHEST_BONUSES[id]
		var value := float(info["value"]) * (EPIC_BONUS_SCALE if epic else 1.0)
		run_bonuses[id] = float(run_bonuses.get(id, 0.0)) + value
		lines.append({"text": "+%d%% %s" % [int(value), tr(str(info["label"]))], "color": info["color"]})
	_refresh_powers()
	var gold := int(round((30 if epic else 15) * gold_multiplier()))
	GameState.add_gold(gold)
	_chests_opened += 1
	lines.append({"text": tr("+%d de oro" % gold), "color": GOLD})
	_show_floating_text(lines)

## Only one at a time: a second chest replaces the text of the first.
var _floating_text: Node2D

func _show_floating_text(lines: Array) -> void:
	if is_instance_valid(_floating_text):
		_floating_text.queue_free()
	_floating_text = preload("res://scripts/components/floating_text.gd").new()
	_floating_text.lines = lines
	_floating_text.target = player
	add_child(_floating_text)

## Bomba: clears regular enemies on screen; élites and the boss take a chunk.
func _detonate_bomb(at: Vector2) -> void:
	SfxPlayer.play("abilities/area_explosion.wav", false)
	_spawn_burst_fx(at, 260.0, Color("ff9a4a"))
	var half := get_viewport_rect().size * 0.5
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var offset: Vector2 = enemy.global_position - player.global_position
		if absf(offset.x) > half.x or absf(offset.y) > half.y:
			continue
		if enemy.is_boss:
			_apply_damage(enemy, 120, false, false, "bomb")
		elif enemy.elite_tier > 0:
			_apply_damage(enemy, 250, false, false, "bomb")
		else:
			_apply_damage(enemy, enemy.hp, false, false, "bomb")

## Debug-build testing aid, used by the HUD's debug buttons.
func debug_action(action: String) -> void:
	if not OS.is_debug_build():
		return
	match action:
		"boss":
			if not boss_spawned:
				spawn_boss()
		"elite":
			spawn_elite(1)
		"miniboss":
			spawn_elite(2)
		"horde":
			run_wave_event("ring" if randf() < 0.5 else "swarm")
		"drops":
			for i in 4:
				spawn_pickup(player.position + Vector2.from_angle(TAU * i / 4.0) * 90.0, [EmberfallPickup.Kind.POTION, EmberfallPickup.Kind.MAGNET, EmberfallPickup.Kind.BOMB, EmberfallPickup.Kind.GOLD_MAGNET][i])
		"active":
			_debug_grow("active")
		"passive":
			_debug_grow("passive")
		"hero_level":
			add_xp(maxi(1, XP_PER_LEVEL - xp))

## Debug ACTIVA / PASIVA: add the next unowned ability of that kind at level 1;
## with every slot full, level the first one below max, and once all are
## maxed evolve the first active that can.
func _debug_grow(kind: String) -> void:
	var is_active_kind := kind == "active"
	var owned: Dictionary = skills if is_active_kind else passives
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
			if ability_level(id) < max_level:
				target = id
				break
	if target.is_empty():
		if is_active_kind:
			for id: String in skills:
				if can_evolve(id):
					_apply_evolution(id)
					_refresh_powers()
					return
		announced.emit("PRUEBA: todo al máximo", GOLD)
		return
	_apply_upgrade(target)
	_refresh_powers()
	announced.emit("PRUEBA: %s NV. %d" % [AbilityCatalog.display_name(target), ability_level(target)], GOLD)

## Debug CAMBIAR: owned abilities of a kind that can be swapped out. Heroes'
## weapons are left out: they are the basic attack.
func debug_swappable(active_kind: bool) -> Array:
	var owned: Dictionary = skills if active_kind else passives
	return owned.keys().filter(func(id: String) -> bool: return not AbilityCatalog.is_weapon(id))

## Debug CAMBIAR: abilities that can take `old_id`'s place (same kind, unowned).
func debug_swap_candidates(old_id: String) -> Array:
	var is_active_kind := AbilityCatalog.is_active(old_id)
	var catalog: Array = AbilityCatalog.ACTIVES.keys() if is_active_kind else AbilityCatalog.PASSIVES.keys()
	var owned: Dictionary = skills if is_active_kind else passives
	return catalog.filter(func(id: String) -> bool: return not owned.has(id))

## Debug CAMBIAR: replace `old_id` with `new_id` at level 1, in the same slot.
func debug_swap(old_id: String, new_id: String) -> bool:
	if not OS.is_debug_build():
		return false
	var is_active_kind := AbilityCatalog.is_active(old_id)
	if old_id not in debug_swappable(is_active_kind) or new_id not in debug_swap_candidates(old_id):
		return false
	var owned: Dictionary = skills if is_active_kind else passives
	_debug_remove_ability(old_id)
	# Rebuild the dict so the new ability keeps the old one's slot.
	var rebuilt := {}
	for id: String in owned:
		rebuilt[new_id if id == old_id else id] = 1 if id == old_id else owned[id]
	if is_active_kind:
		skills = rebuilt
	else:
		passives = rebuilt
		if new_id == "vitality":
			player.max_hp += VITALITY_HP
			player.heal(VITALITY_HP)
	_refresh_powers()
	announced.emit("PRUEBA: %s → %s NV. 1" % [AbilityCatalog.display_name(old_id), AbilityCatalog.display_name(new_id)], GOLD)
	return true

## Undoes what owning `id` set up: its evolution, its persistent nodes and,
## for Vitalidad, the max HP it granted. Leaves the dict entry to the caller.
func _debug_remove_ability(id: String) -> void:
	skill_timers.erase(id)
	evolved.erase(id)
	if id == "vitality":
		player.max_hp = maxi(1, player.max_hp - VITALITY_HP * passive_level(id))
		player.hp = mini(player.hp, player.max_hp)
	# queue_free is deferred: drop the references now so _refresh_powers
	# builds fresh nodes this same frame.
	match id:
		"chain":
			_storm_queue.clear()
		"orbital":
			if is_instance_valid(_orbital_wave):
				_orbital_wave.queue_free()
			_orbital_wave = null
		"fire":
			if is_instance_valid(_fire_aura):
				_fire_aura.queue_free()
			_fire_aura = null
		"blizzard":
			if is_instance_valid(_perpetual_winter):
				_perpetual_winter.queue_free()
			_perpetual_winter = null
		"aegis":
			aegis_charges = 0
			if is_instance_valid(_aegis_bubble):
				_aegis_bubble.queue_free()
			_aegis_bubble = null
		"familiar":
			for familiar in _familiars:
				if is_instance_valid(familiar):
					familiar.queue_free()
			_familiars.clear()

# --- Hero basic attack --------------------------------------------------------

const PROJECTILE_SPEED := 520.0
## Tuned so the default (ranged) reach lands past melee/mid-range without
## covering the whole arena — enemies spawn 540px out, so a shot needs to let
## some of them close in first instead of sniping everything on spawn.
const PROJECTILE_BASE_LIFETIME := 1.0
const BASIC_ATTACK_BASE_DAMAGE := 20

## Effective reach of the hero's own weapon — same speed/lifetime math
## _fire_weapon uses, exposed for the temporary debug range overlay.
func player_attack_range() -> float:
	return weapon_range(own_weapon_id())

func weapon_range(id: String) -> float:
	var hero_data := AbilityCatalog.weapon_hero(id)
	var range_scale := hero_data.attack_range_scale if hero_data != null else 1.0
	var stats := AbilityCatalog.weapon_stats(skill_level(id))
	return PROJECTILE_SPEED * PROJECTILE_BASE_LIFETIME * range_scale * float(stats["range"])

## Whether a world position is inside the visible screen, `inset` px in from
## the edges so a target counts only once it is properly in view. Uses the
## real canvas transform, so it follows the camera (smoothing, shake, zoom).
func is_on_screen(world_position: Vector2, inset: float = 16.0) -> bool:
	var screen := get_viewport_rect().grow(-inset)
	return screen.has_point(get_viewport().get_canvas_transform() * world_position)

## Attacks per weapon, for every-Nth effects and alternating swing frames.
var _weapon_attack_counts := {}
## Shots a multi-shot attack still owes, per weapon id (see _fire_weapon).
var _weapon_bursts := {}
## Gap between the shots of one volley; shortened when needed so a volley
## always ends before the weapon's next attack.
const WEAPON_BURST_GAP := 0.07

## A weapon fires once its interval has passed and an enemy is in range;
## with nobody in range it stays ready and fires as soon as one shows up.
func _tick_weapon(id: String) -> void:
	var hero_data := AbilityCatalog.weapon_hero(id)
	if hero_data == null:
		return
	var stats := AbilityCatalog.weapon_stats(skill_level(id))
	var interval := maxf(0.25, EmberfallPlayer.BASE_ATTACK_INTERVAL * attack_speed_multiplier() * hero_data.attack_speed_modifier * float(stats["interval"]))
	if float(skill_timers.get(id, 0.0)) < interval:
		return
	skill_timers[id] = interval
	if _fire_weapon(id, hero_data, stats, interval):
		skill_timers[id] = 0.0
		if id == own_weapon_id():
			player.play_attack()

## Hero weapon: aimed at the nearest enemy in range. Grows with its own
## level plus passives (Fuerza, Enfriamiento, Velocidad de proyectil,
## Crítico) and permanent upgrades/equipment; Amplitud is only for the
## abilities. Several shots (weapon level, volley evolution) go out as a quick volley,
## each shot re-aimed at the nearest enemy not already doomed by the shots in
## flight — so a lone enemy takes them all.
func _fire_weapon(id: String, hero_data: CharacterData, stats: Dictionary, interval: float) -> bool:
	# Gate candidates by the real attack range instead of just picking the
	# globally nearest, which read as infinite range.
	var attack_range := weapon_range(id)
	# ...and by what the player can actually see: the phone screen is much
	# narrower than the weapon's reach, so without this the hero sniped
	# enemies that were still off-screen to the sides.
	var living_enemies := enemies.filter(func(e): return is_instance_valid(e) and not e.dead and e.global_position.distance_to(player.global_position) <= attack_range and is_on_screen(e.global_position))
	if living_enemies.is_empty():
		return false
	living_enemies.sort_custom(func(a, b):
		return player.global_position.distance_squared_to(a.global_position) < player.global_position.distance_squared_to(b.global_position)
	)
	var bonus_damage := _up("damage") + int(round(_eq("damage")))
	var base_damage := (BASIC_ATTACK_BASE_DAMAGE + bonus_damage * 2) * float(stats["damage"])
	var evo_trait := AbilityCatalog.weapon_trait(id) if is_evolved(id) else ""
	if evo_trait != "":
		base_damage *= AbilityCatalog.weapon_evo_damage(id)
	var evo_power := AbilityCatalog.weapon_evo_power(id)
	var final_damage := int(round(base_damage * damage_multiplier() * hero_data.damage_modifier))
	var attack_count := int(_weapon_attack_counts.get(id, 0)) + 1
	_weapon_attack_counts[id] = attack_count
	if attack_count % 3 == 0:
		if evo_trait == "quake":
			_weapon_quake(id, hero_data, int(final_damage * evo_power))
		elif evo_trait == "meteor":
			_spawn_meteor(living_enemies[0].global_position, (METEOR_BASE_RADIUS + 20.0) * area_multiplier(), int(final_damage * evo_power), METEOR_TELEGRAPH, false, id)

	# Some melee heroes (e.g. Theron) land an area hit instead of a
	# single-target one every Nth swing — that replaces this attack entirely.
	if hero_data.attack_aoe_every > 0 and attack_count % hero_data.attack_aoe_every == 0:
		_trigger_melee_aoe(id, hero_data, final_damage)
		return true

	var shot_count := weapon_shot_count(stats, evo_trait)
	var shot := {
		"id": id,
		"hero": hero_data,
		"damage": final_damage,
		"range": attack_range,
		"range_scale": hero_data.attack_range_scale * float(stats["range"]),
		"frames": _shot_frame_names(hero_data, attack_count),
		"pierce": 999 if evo_trait == "pierce" else int(stats["pierce"]),
		"evolved": evo_trait != "",
	}
	_fire_weapon_shot(shot)
	if shot_count > 1:
		shot["left"] = shot_count - 1
		shot["gap"] = minf(WEAPON_BURST_GAP, interval * 0.8 / float(shot_count - 1))
		shot["clock"] = 0.0
		_weapon_bursts[id] = shot
	else:
		_weapon_bursts.erase(id)
	return true

## Shots per weapon attack: its level and the volley evolution. Amplitud
## doesn't count here (it is only for the abilities).
func weapon_shot_count(stats: Dictionary, evo_trait: String) -> int:
	return 1 + int(stats["shots"]) + (2 if evo_trait == "volley" else 0)

## Fires the shots a volley still owes, spaced by its gap. A volley with no
## target left (all dead, out of range or off screen) is dropped.
func _tick_weapon_bursts(delta: float) -> void:
	for id in _weapon_bursts.keys():
		var shot: Dictionary = _weapon_bursts[id]
		if not skills.has(id):
			_weapon_bursts.erase(id)
			continue
		shot["clock"] = float(shot["clock"]) + delta
		while int(shot["left"]) > 0 and float(shot["clock"]) >= float(shot["gap"]):
			shot["clock"] = float(shot["clock"]) - float(shot["gap"])
			shot["left"] = int(shot["left"]) - 1
			if not _fire_weapon_shot(shot):
				shot["left"] = 0
		if int(shot["left"]) <= 0:
			_weapon_bursts.erase(id)

## One projectile of a weapon attack, aimed at the current best target.
func _fire_weapon_shot(shot: Dictionary) -> bool:
	var target := _weapon_target(float(shot["range"]))
	if target == null:
		return false
	var hero_data: CharacterData = shot["hero"]
	SfxPlayer.play("combat/basic_melee.wav" if hero_data.attack_range_scale < 1.0 else "combat/basic_projectile.wav")
	var projectile := EmberfallProjectile.new()
	projectile.position = player.projectile_origin.global_position if is_instance_valid(player.projectile_origin) else player.position
	projectile.setup(target.position, int(shot["damage"]), hero_data.attack_color, hero_data.attack_sprite_folder, float(shot["range_scale"]), shot["frames"])
	projectile.speed = PROJECTILE_SPEED * proj_speed_multiplier()
	projectile.set_meta("hit_enemies", [])
	projectile.set_meta("collision_from", projectile.global_position)
	projectile.set_meta("max_pierces", int(shot["pierce"]))
	projectile.set_meta("source", str(shot["id"]))
	projectile.set_meta("aim_target", target)
	if bool(shot["evolved"]):
		projectile.modulate = Color(1.3, 1.12, 0.65)
	projectile.set_meta("hero", hero_data)
	projectile.tree_exiting.connect(_on_projectile_removed.bind(projectile))
	add_child(projectile)
	projectiles.append(projectile)
	return true

## Nearest on-screen enemy within `attack_range` whose remaining HP isn't
## already covered by the weapon shots flying at it; when every candidate is
## covered (e.g. a lone enemy) it's simply the nearest one.
func _weapon_target(attack_range: float) -> EmberfallEnemy:
	var origin := player.global_position
	var max_distance_squared := attack_range * attack_range
	var nearest: EmberfallEnemy
	var nearest_distance := INF
	var open_target: EmberfallEnemy
	var open_distance := INF
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var distance := origin.distance_squared_to(enemy.global_position)
		if distance > max_distance_squared or (distance >= nearest_distance and distance >= open_distance):
			continue
		if not is_on_screen(enemy.global_position):
			continue
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
		if distance < open_distance and _incoming_weapon_damage(enemy) < enemy.hp:
			open_target = enemy
			open_distance = distance
	return open_target if open_target != null else nearest

## Damage of the weapon shots aimed at `enemy` that haven't reached it yet.
func _incoming_weapon_damage(enemy: EmberfallEnemy) -> int:
	var total := 0
	for projectile in projectiles:
		if is_instance_valid(projectile) and projectile.get_meta("aim_target", null) == enemy and not (projectile.get_meta("hit_enemies", []) as Array).has(enemy):
			total += projectile.damage_amount
	return total

## Heroes with explicit frames (melee packs like Darven/Kaelgor) just use
## them. Heroes with alternating variants (Mordrak's two swing directions)
## get a single frame that flips each attack instead of looping both.
func _shot_frame_names(hero_data: CharacterData, attack_count: int) -> PackedStringArray:
	var alt_names := hero_data.attack_alt_frame_names
	if alt_names.size() >= 2:
		return PackedStringArray([alt_names[attack_count % alt_names.size()]])
	return hero_data.attack_frame_names

## Theron-style every-Nth-attack burst: hits every enemy in range at once
## instead of the usual single target, with its own (bigger) visual cue.
func _trigger_melee_aoe(id: String, hero_data: CharacterData, hit_damage: int) -> void:
	SfxPlayer.play("combat/basic_melee.wav")
	var radius := hero_data.attack_aoe_radius * float(AbilityCatalog.weapon_stats(skill_level(id))["range"])
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(player.global_position) < radius:
			if not _apply_damage(enemy, hit_damage, false, true, id):
				_apply_hero_guaranteed_status(enemy, hero_data, id)
			if is_evolved(id):
				_weapon_evo_hit(id, enemy, enemy.global_position, hit_damage, player.global_position.direction_to(enemy.global_position))
	var fx := EmberfallProjectile.new()
	fx.position = player.position
	fx.setup(player.position, 0, hero_data.attack_color, hero_data.attack_sprite_folder, 0.4, hero_data.attack_aoe_frame_names, 0.5)
	add_child(fx)

func _process(_delta: float) -> void:
	_update_time_scale()
	if GameState.screen != "playing":
		return
	for projectile in projectiles:
		if not is_instance_valid(projectile):
			continue
		var from: Vector2 = projectile.get_meta("collision_from", projectile.global_position)
		var to := projectile.global_position
		projectile.set_meta("collision_from", to)
		for enemy in _projectile_candidates(from, to):
			if not is_instance_valid(enemy) or enemy.dead:
				continue
			var hit_enemies: Array = projectile.get_meta("hit_enemies", [])
			if hit_enemies.has(enemy) or _segment_distance_squared(enemy.global_position, from, to) >= PROJECTILE_HIT_RADIUS * PROJECTILE_HIT_RADIUS:
				continue
			hit_enemies.append(enemy)
			projectile.set_meta("hit_enemies", hit_enemies)
			var hit_pos: Vector2 = enemy.global_position
			var source := str(projectile.get_meta("source", "basic"))
			if not _apply_damage(enemy, projectile.damage_amount, false, true, source):
				_apply_hero_guaranteed_status(enemy, projectile.get_meta("hero", null), source)
			if AbilityCatalog.is_weapon(source) and is_evolved(source):
				_weapon_evo_hit(source, enemy, hit_pos, projectile.damage_amount, projectile.global_position.direction_to(hit_pos))
			_spawn_impact_flash(hit_pos, projectile.color)
			if hit_enemies.size() > int(projectile.get_meta("max_pierces", 0)):
				projectile.queue_free()
			break

## The visible part of the world plus a margin, refreshed every physics tick.
## Enemies outside it don't redraw.
const VIEW_MARGIN := 120.0
var view_rect := Rect2()

## Enemies move and get pushed after the grid is built, within the same tick.
const GRID_SLACK := 16.0
var _grid_tick := -1

## Enemies that may be within `radius` of a point: the caller still checks the
## exact distance. Much cheaper than walking every enemy, for anything that
## hit-tests on every frame (moons, skill projectiles).
func enemies_near(at: Vector2, radius: float) -> Array:
	if _grid_tick != Engine.get_physics_frames():
		_rebuild_projectile_enemy_grid()
	var reach := Vector2.ONE * (radius + GRID_SLACK)
	return _grid_cells(at - reach, at + reach)

func _rebuild_projectile_enemy_grid() -> void:
	_grid_tick = Engine.get_physics_frames()
	_projectile_enemy_grid.clear()
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var cell := _projectile_grid_cell(enemy.global_position)
		if not _projectile_enemy_grid.has(cell):
			_projectile_enemy_grid[cell] = []
		_projectile_enemy_grid[cell].append(enemy)

func _projectile_grid_cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / PROJECTILE_GRID_CELL_SIZE), floori(point.y / PROJECTILE_GRID_CELL_SIZE))

func _projectile_candidates(from: Vector2, to: Vector2) -> Array:
	var low := Vector2(minf(from.x, to.x), minf(from.y, to.y)) - Vector2.ONE * PROJECTILE_HIT_RADIUS
	var high := Vector2(maxf(from.x, to.x), maxf(from.y, to.y)) + Vector2.ONE * PROJECTILE_HIT_RADIUS
	return _grid_cells(low, high)

func _grid_cells(low: Vector2, high: Vector2) -> Array:
	var result: Array = []
	var first := _projectile_grid_cell(low)
	var last := _projectile_grid_cell(high)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			var cell := Vector2i(x, y)
			if _projectile_enemy_grid.has(cell):
				result.append_array(_projectile_enemy_grid[cell])
	return result

func _segment_distance_squared(point: Vector2, from: Vector2, to: Vector2) -> float:
	var segment := to - from
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_squared_to(from)
	var t := clampf((point - from).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_squared_to(from + segment * t)

## Golden weapon traits that fire on every hit (AbilityCatalog.WEAPON_EVOLUTIONS).
const EVO_BLAST_RADIUS := 64.0
const EVO_CHAIN_RANGE := 170.0
func _weapon_evo_hit(id: String, enemy: EmberfallEnemy, at: Vector2, hit_damage: int, dir: Vector2) -> void:
	var hero_data := AbilityCatalog.weapon_hero(id)
	var power := AbilityCatalog.weapon_evo_power(id)
	match AbilityCatalog.weapon_trait(id):
		"blast":
			var radius := EVO_BLAST_RADIUS * area_multiplier()
			for other in enemies.duplicate():
				if is_instance_valid(other) and not other.dead and other != enemy and other.global_position.distance_to(at) < radius:
					if not _apply_damage(other, int(hit_damage * power), false, false, id):
						_apply_hero_guaranteed_status(other, hero_data, id)
			_spawn_burst_fx(at, radius, hero_data.attack_color if hero_data else EmberfallFx.GOLD)
		"pool":
			_spawn_poison_pool(at, int(power), id)
		"split":
			for turn in [-0.7, 0.7]:
				_spawn_shard(at, dir.rotated(turn), maxi(1, int(hit_damage * power)), 0, 0.8, 420.0 * proj_speed_multiplier(), false, id, 1)
		"chain":
			var hit: Array = [enemy]
			var from := at
			for jump in 2:
				var pool := enemies.filter(func(e): return is_instance_valid(e) and not e.dead and not hit.has(e))
				var next := nearest_from(pool, from, EVO_CHAIN_RANGE)
				if next == null:
					break
				hit.append(next)
				_spawn_chain_fx(from, next.global_position)
				from = next.global_position
				if not _apply_damage(next, int(hit_damage * power), false, true, id):
					_apply_hero_guaranteed_status(next, hero_data, id)
		"leech":
			if randf() < power:
				player.heal(1)
				spawn_sparks(player.global_position, Color("ff5a6e"), 6, 90.0)
		"execute":
			if is_instance_valid(enemy) and not enemy.dead and not enemy.is_boss and enemy.hp <= int(enemy.max_hp * power):
				spawn_ring(at, EmberfallFx.GOLD, 30.0, 0.25, 3.0)
				_apply_damage(enemy, enemy.hp + 1, false, false, id)

## Falla Sísmica / Vendaval de Acero: every 3rd attack hits all around.
func _weapon_quake(id: String, hero_data: CharacterData, hit_damage: int) -> void:
	var at := player.global_position
	var radius := 130.0 * area_multiplier()
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and not enemy.dead and enemy.global_position.distance_to(at) < radius:
			if not _apply_damage(enemy, hit_damage, false, true, id):
				enemy.knockback(at.direction_to(enemy.global_position) * 380.0)
	spawn_ring(at, EmberfallFx.GOLD, radius, 0.4, 7.0)
	_spawn_burst_fx(at, radius, hero_data.attack_color)
	hit_stop(0.04)

## HERO-01: ties each mage's element to their weapon instead of luck
## (AUD-05) — Vaelor's fire always burns, Azyren's ice always briefly
## freezes, Orven's poison always poisons, whoever wields it.
func _apply_hero_guaranteed_status(enemy: EmberfallEnemy, hero_data: CharacterData, source: String) -> void:
	if not is_instance_valid(enemy) or enemy.dead:
		return
	if hero_data == null:
		return
	match hero_data.guaranteed_status:
		"burn": enemy.apply_burn(3.0 * duration_multiplier(), 5, source)
		"freeze": enemy.apply_freeze(0.5 * duration_multiplier())
		"poison": enemy.apply_poison(3.0 * duration_multiplier(), 4, 1, source)

## Grants the kill, drops gold OR xp (never both), and ends the run in
## victory once the stage boss falls.
func _on_enemy_killed(enemy: EmberfallEnemy) -> void:
	kills += 1
	# Under the hourglass a regular kill pays double; élites and bosses come
	# with the clock, so they already arrive as often as in a normal run.
	var pays := int(clock_speed()) if enemy.elite_tier == 0 and not enemy.is_boss else 1
	_reward_kills += pays
	_note_corona_kill(enemy)
	if enemy.poison_timer > 0.0:
		_poison_kills += 1
		_spread_contagion(enemy.global_position)
	if enemy.elite_tier > 0:
		_elite_kills += 1
	var bestiary_key := BestiaryCatalog.key_for(enemy)
	_kills_by_type[bestiary_key] = int(_kills_by_type.get(bestiary_key, 0)) + 1
	_spawn_death_fx(enemy)
	if enemy.elite_tier > 0:
		var chest: int = EmberfallPickup.Kind.EPIC_CHEST if enemy.elite_tier >= 2 else EmberfallPickup.Kind.CHEST
		spawn_pickup(enemy.global_position, chest)
		# Élites drop an orange gem, mini-bosses a golden one.
		var gem_tier := 2 if enemy.elite_tier >= 2 else 1
		spawn_xp(enemy.global_position + Vector2(24, 0), gem_tier)
		_drop_coins(enemy.global_position + Vector2(-24, 0), enemy.gold_value)
	elif randf() < 0.15:
		_drop_coins(enemy.global_position, enemy.gold_value * pays)
	elif _elite_kills > 0 and not enemy.is_boss and randf() < ORANGE_GEM_CHANCE:
		spawn_xp(enemy.global_position, 1, pays)
	else:
		spawn_xp(enemy.global_position, 0, pays)
	if enemy.elite_tier == 0 and not enemy.is_boss:
		_roll_small_drop(enemy.global_position, pays)
	else:
		_roll_equipment_loot(enemy)
	if _effects.has("heart_drop") and randf() < EquipmentCatalog.HEART_DROP_CHANCE:
		spawn_pickup(enemy.global_position + Vector2(0, 18), EmberfallPickup.Kind.POTION)
	if _effects.has("void_burst") and randf() < EquipmentCatalog.VOID_BURST_CHANCE:
		# Deferred so a burst that kills doesn't chain inside this call.
		_void_burst.call_deferred(enemy.global_position, int(round(EquipmentCatalog.VOID_BURST_DAMAGE * damage_multiplier())), 1.0, "equipment")
	if enemy == boss:
		SfxPlayer.play("boss/boss_defeated.wav", false)
		end_run(true)
	else:
		SfxPlayer.play("combat/enemy_death.wav")

## Élites may drop an item, bosses always do (GameState.LOOT_TABLES).
func _roll_equipment_loot(enemy: EmberfallEnemy) -> void:
	var source := "boss" if enemy.is_boss else ("miniboss" if enemy.elite_tier >= 2 else "elite")
	var drop := GameState.roll_loot(source, EquipmentCatalog.set_for_chapter(_chapter))
	if drop.is_empty():
		return
	_loot.append(drop)
	var rarity := str(drop["rarity"])
	announced.emit("¡Botín: %s (%s)!" % [str(EquipmentCatalog.recipe(str(drop["id"])).get("name", "")), str(EquipmentCatalog.RARITY_LABELS.get(rarity, "")).to_lower()], EquipmentCatalog.RARITY_COLORS.get(rarity, GOLD))

## Bosses draw their own art, so their death is a plain big ember burst.
func _spawn_death_fx(enemy: EmberfallEnemy) -> void:
	var fx := EmberfallDeathFx.new()
	fx.position = enemy.global_position
	if enemy.is_boss:
		fx.size = 150.0
		fx.ember = Color("2de1d0")
	else:
		fx.size = enemy.visual_size()
		fx.tint = Color.WHITE if enemy.uses_own_art() else enemy.visual_tint()
		fx.texture = enemy.death_texture()
		fx.flip = enemy.faces_left()
	add_child(fx)

## Past this many orbs on the field, new drops merge into the nearest orb of
## the same kind instead of adding nodes (keeps late game fast and readable).
const ORB_CAP := 120
## What each gem tier is worth, in blue gems: blue, orange (x6), golden (x2 the orange).
const GEM_TIER_VALUE := [1, 6, 12]
## Once the first élite of the run falls, regular kills may drop orange gems.
const ORANGE_GEM_CHANCE := 0.08

## `copies`: one orb worth that many gems (the hourglass's double pay).
func spawn_xp(at: Vector2, gem_tier: int = 0, copies := 1) -> void:
	_spawn_orb(at, GEM_TIER_VALUE[gem_tier] * maxi(1, copies), false, gem_tier)

func spawn_gold(at: Vector2, amount: int) -> void:
	_spawn_orb(at, amount, true)

func _spawn_orb(at: Vector2, amount: int, gold: bool, gem_tier: int = 0, gems := false) -> void:
	# Special gems never merge, so they stay visible as the reward they are.
	if gem_tier == 0 and not gems and orbs.size() >= ORB_CAP and _merge_orb(at, amount, gold):
		return
	var orb := EmberfallXPOrb.new()
	orb.position = at
	orb.setup(amount, gold, gem_tier, gems)
	orb.tree_exiting.connect(_on_orb_removed.bind(orb))
	add_child(orb)
	orbs.append(orb)

func _merge_orb(at: Vector2, amount: int, gold: bool) -> bool:
	var best: EmberfallXPOrb
	var best_distance := INF
	for orb in orbs:
		if not is_instance_valid(orb) or orb.collected or orb.is_gold != gold or orb.tier != 0 or orb.is_gems:
			continue
		var distance: float = orb.global_position.distance_squared_to(at)
		if distance < best_distance:
			best_distance = distance
			best = orb
	if best == null:
		return false
	best.absorb(amount)
	return true

# --- Passive stats --------------------------------------------------------------

func passive_level(id: String) -> int:
	return int(passives.get(id, 0))

## Permanent upgrade level (UpgradeCatalog), bought between runs — as it was
## when this run started (see _run_upgrades).
func _up(id: String) -> int:
	return int(_run_upgrades.get(id, 0))

func pickup_radius() -> float:
	return (80.0 + passive_level("magnet") * 35.0 + _up("magnet") * 20.0 + (60.0 if is_evolved("familiar") else 0.0)) * (1.0 + _eq("magnet") / 100.0 + _bonus("pickup"))

func damage_multiplier() -> float:
	return 1.0 + passive_level("might") * 0.10 + _up("damage") * 0.03 + _eq("damage_pct") / 100.0 + _bonus("damage")

func boss_damage_multiplier() -> float:
	return 1.0 + _up("boss_damage") * 0.10

func xp_multiplier() -> float:
	return 1.0 + _up("growth") * 0.04 + _eq("xp") / 100.0 + _bonus("xp")

func gold_multiplier() -> float:
	return 1.0 + _up("greed") * 0.10 + _eq("gold") / 100.0 + _bonus("gold")

func luck_multiplier() -> float:
	return 1.0 + _up("luck") * 0.25

## Extra seconds of invulnerability after taking a hit (player.gd).
func invuln_bonus() -> float:
	return _up("invuln") * 0.15

## Movement speed is not a level-up pick: in a run it only grows with chests.
func speed_multiplier() -> float:
	return 1.0 + _bonus("move_speed")

## Half-hearts per second.
func regen_per_second() -> float:
	return passive_level("regen") * 0.03 + _up("regen") * (1.0 / 30.0)

## Chance that a hit is fully blocked. Every source adds up (passive, upgrade,
## helmet, Cavernas set, chests), so it stops at ARMOR_BLOCK_CAP: past that the
## hero would be almost untouchable.
const ARMOR_BLOCK_CAP := 0.6

func armor_block_chance() -> float:
	return minf(ARMOR_BLOCK_CAP, passive_level("armor") * 0.08 + _up("armor") * 0.03 + _eq("block") / 100.0 + _bonus("armor"))

func crit_chance() -> float:
	return passive_level("crit") * 0.08 + _up("crit") * 0.03 + _eq("crit") / 100.0 + _bonus("crit_chance")

func crit_multiplier() -> float:
	return 1.5 + passive_level("crit") * 0.2 + _bonus("crit_damage")

## Basic attack: Enfriamiento, like every ability, plus the chests' attack
## speed bonus, which is only for this.
func attack_speed_multiplier() -> float:
	return maxf(0.4, cooldown_multiplier() - _bonus("attack_speed"))

func cooldown_multiplier() -> float:
	return maxf(0.4, 1.0 - passive_level("cooldown") * 0.06 - _up("cooldown") * 0.03 - _eq("cooldown") / 100.0)

func area_multiplier() -> float:
	return 1.0 + passive_level("area") * 0.10 + _up("area") * 0.05 + _eq("area") / 100.0 + _bonus("area")

func duration_multiplier() -> float:
	return 1.0 + passive_level("duration") * 0.15 + _up("duration") * 0.08

## Amplitud: extra projectiles for the abilities, never for the basic attack.
func amount_bonus() -> int:
	return passive_level("amount") + _up("amount")

## Rebote (permanent): extra bolts for Cadena Eléctrica, extra wall bounces
## for Esquirla Errante.
func bounce_bonus() -> int:
	return _up("bounce")

func proj_speed_multiplier() -> float:
	return 1.0 + passive_level("proj_speed") * 0.15 + _up("proj_speed") * 0.08 + _eq("proj_speed") / 100.0

# --- Evolution hint and stats list (HUD) -----------------------------------------

## Partners to show on a level-up card, like Vampire Survivors' "evo:": only
## for evolutions the player has already made once (GameState.
## discovered_evolutions). An active or weapon card shows its passive; a
## passive card shows the actives (and this hero's weapon) it evolves.
## Evolutions already made in this run are left out.
func evolution_hint(option: String) -> Array[String]:
	var found: Array[String] = []
	if AbilityCatalog.is_passive(option):
		var candidates: Array[String] = []
		for id in AbilityCatalog.ACTIVES:
			candidates.append(str(id))
		candidates.append(own_weapon_id())
		for id in candidates:
			if AbilityCatalog.evolution_partner(id) == option and id in GameState.discovered_evolutions and not is_evolved(id):
				found.append(id)
		# Owned ones first: those are the ones this pick brings closer.
		found.sort_custom(func(a: String, b: String) -> bool: return skills.has(a) and not skills.has(b))
		return found.slice(0, 3)
	if AbilityCatalog.has_evolution(option) and option in GameState.discovered_evolutions and not is_evolved(option):
		found.append(AbilityCatalog.evolution_partner(option))
	return found

## Base move speed of the hero (player.gd), to show movement as a percentage.
const PLAYER_BASE_SPEED := 220.0

## Rows of the stats list on the left of the HUD (Nordic Ashes style): the
## run's passives and chests plus permanent upgrades and equipment, as the
## formulas above already add them. Only stats that differ from the base.
## Each row: {id (upgrade icon), text}.
func run_stat_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	_stat_row(rows, "damage", damage_multiplier() - 1.0, "pct")
	_stat_row(rows, "cooldown", cooldown_multiplier() - 1.0, "pct")
	_stat_row(rows, "area", area_multiplier() - 1.0, "pct")
	_stat_row(rows, "duration", duration_multiplier() - 1.0, "pct")
	_stat_row(rows, "amount", float(amount_bonus()), "count")
	_stat_row(rows, "proj_speed", proj_speed_multiplier() - 1.0, "pct")
	_stat_row(rows, "crit", crit_chance(), "chance")
	_stat_row(rows, "armor", armor_block_chance(), "chance")
	_stat_row(rows, "regen", regen_per_second() * 30.0, "regen")
	_stat_row(rows, "magnet", pickup_radius() / 80.0 - 1.0, "pct")
	if is_instance_valid(player):
		_stat_row(rows, "speed", player.speed / PLAYER_BASE_SPEED * speed_multiplier() - 1.0, "pct")
	_stat_row(rows, "growth", xp_multiplier() - 1.0, "pct")
	_stat_row(rows, "greed", gold_multiplier() - 1.0, "pct")
	_stat_row(rows, "luck", luck_multiplier() - 1.0, "pct")
	_stat_row(rows, "boss_damage", boss_damage_multiplier() - 1.0, "pct")
	return rows

func _stat_row(rows: Array[Dictionary], id: String, value: float, kind: String) -> void:
	if absf(value) < 0.0005:
		return
	rows.append({"id": id, "text": stat_value_text(value, kind)})

## "+35%", "-17,5%", "25%", "+2", "+0,9/min" (hearts per minute). Comma
## decimals in Spanish.
static func stat_value_text(value: float, kind: String, comma := true) -> String:
	var text := ""
	match kind:
		"count":
			text = "%+d" % int(value)
		"regen":
			text = "+%s/min" % _short_number(value, comma)
		"chance":
			text = "%s%%" % _short_number(value * 100.0, comma)
		_:
			text = ("+" if value > 0.0 else "-") + "%s%%" % _short_number(absf(value) * 100.0, comma)
	return text

static func _short_number(value: float, comma: bool) -> String:
	var rounded := snappedf(value, 0.1)
	if is_equal_approx(rounded, roundf(rounded)):
		return str(int(roundf(rounded)))
	var text := "%.1f" % rounded
	return text.replace(".", ",") if comma else text

# --- Level-up -------------------------------------------------------------------

## Every level is the same length: what changes is the share of it that a gem
## fills (blue_gem_percent). Large enough that a +4 % bonus still counts when a
## gem is worth 0.25 %.
const XP_PER_LEVEL := 10000
## Percentage of the level a blue gem fills: [up to this level, %]. From
## there on, BLUE_GEM_LAST_PERCENT.
const BLUE_GEM_PERCENT := [[1, 15.0], [3, 10.0], [4, 8.0], [5, 6.0], [6, 5.0], [7, 4.0], [9, 3.0], [11, 2.0], [14, 1.0], [19, 0.5]]
const BLUE_GEM_LAST_PERCENT := 0.25

static func blue_gem_percent(hero_level: int) -> float:
	for step in BLUE_GEM_PERCENT:
		if hero_level <= int(step[0]):
			return float(step[1])
	return BLUE_GEM_LAST_PERCENT

## A gem worth `blue_gems` blue ones. They are added one by one, so a pile
## that crosses a level fills the next one at that level's percentage.
func collect_gem(blue_gems: int) -> void:
	for i in blue_gems:
		_gain_xp(int(round(XP_PER_LEVEL * blue_gem_percent(level) / 100.0 * xp_multiplier())))
	_open_pending_level_up()

func add_xp(amount: int) -> void:
	_gain_xp(amount)
	_open_pending_level_up()

func _gain_xp(amount: int) -> void:
	xp += amount
	while xp >= XP_PER_LEVEL:
		xp -= XP_PER_LEVEL
		level += 1
		pending_levels += 1

func _open_pending_level_up() -> void:
	if pending_levels > 0 and GameState.screen != "level_up":
		_present_level_up()

## AUD-07: once every slot is full and maxed there may be nothing left to
## offer — showing that screen would leave the player stuck looking at zero
## choices forever. Auto-resolve each such pending level with a small gold
## bonus instead, and only actually open the screen once there's a real
## choice to offer.
func _present_level_up() -> void:
	current_level_up_options = _roll_level_up_options()
	if current_level_up_options.is_empty():
		GameState.gold += 20
		GameState.gold_changed.emit(GameState.gold)
		pending_levels = maxi(0, pending_levels - 1)
		if pending_levels > 0:
			_present_level_up()
		elif GameState.screen == "level_up":
			GameState.change_screen("playing")
		return
	if GameState.screen != "level_up":
		GameState.change_screen("level_up")
		SfxPlayer.play("progression/level_up.wav", false)

## Level shown on a card: the current level of an owned ability, 0 if new.
func ability_level(id: String) -> int:
	return passive_level(id) if AbilityCatalog.is_passive(id) else skill_level(id)

func can_evolve(active_id: String) -> bool:
	if not AbilityCatalog.has_evolution(active_id):
		return false
	if skill_level(active_id) < MAX_ABILITY_LEVEL or is_evolved(active_id):
		return false
	var partner := AbilityCatalog.evolution_partner(active_id)
	return passive_level(partner) >= AbilityCatalog.passive_max_level(partner)

## Every non-evolution option that could be picked right now, with its
## weight: upgrades of what you already own are 3× as likely as something
## new, so builds come together instead of spreading thin.
func _upgrade_candidates(exclude: Array[String] = []) -> Dictionary:
	var result := {}
	for id: String in skills:
		if AbilityCatalog.is_weapon(id) and id not in banished and id not in exclude and skill_level(id) < MAX_ABILITY_LEVEL:
			result[id] = 3.0
	# Other heroes' weapons, once unlocked with their challenge.
	for id: String in GameState.unlocked_weapons:
		if not skills.has(id) and id not in banished and id not in exclude and skills.size() < AbilityCatalog.ACTIVE_SLOTS:
			result[id] = 1.0
	for id in AbilityCatalog.ACTIVES:
		if id in banished or id in exclude:
			continue
		if not skills.has(id) and not GameState.is_ability_unlocked(id):
			continue
		if skills.has(id):
			if skill_level(id) < MAX_ABILITY_LEVEL:
				result[id] = 3.0
		elif skills.size() < AbilityCatalog.ACTIVE_SLOTS:
			result[id] = 1.0
	for id in AbilityCatalog.PASSIVES:
		if id in banished or id in exclude:
			continue
		if passives.has(id):
			if passive_level(id) < AbilityCatalog.passive_max_level(id):
				result[id] = 3.0
		elif passives.size() < AbilityCatalog.PASSIVE_SLOTS:
			result[id] = 1.0
	return result

## Up to 3 cards: any ready evolution first (golden card), then a weighted
## mix of actives and passives.
func _roll_level_up_options(exclude: Array[String] = []) -> Array[String]:
	var options: Array[String] = []
	for id in skills:
		if can_evolve(id) and options.size() < 3:
			options.append(AbilityCatalog.evolution_option(id))
	var candidates := _upgrade_candidates(exclude)
	while options.size() < 3 and not candidates.is_empty():
		var pick := _weighted_pick(candidates)
		options.append(pick)
		candidates.erase(pick)
	return options

func _weighted_pick(weights: Dictionary) -> String:
	var total := 0.0
	for w in weights.values():
		total += float(w)
	var roll := randf() * total
	for id in weights:
		roll -= float(weights[id])
		if roll <= 0.0:
			return id
	return weights.keys().back()

## The level-up panel's queue_free() is deferred (still alive/clickable for
## the rest of the frame it was freed on), so a fast double-tap on the same
## button can fire this twice before the panel is actually gone. `_choice_locked`
## closes that window; the deferred unlock only re-opens it once this frame
## has fully finished, well before the rebuilt panel could be tapped again.
var _choice_locked := false

func choose_power(option_id: String) -> void:
	if _choice_locked or GameState.screen != "level_up" or option_id not in current_level_up_options:
		return
	if AbilityCatalog.is_evolution(option_id) and not can_evolve(AbilityCatalog.evolution_source(option_id)):
		return
	_choice_locked = true
	call_deferred("_unlock_choice")
	if AbilityCatalog.is_evolution(option_id):
		_apply_evolution(AbilityCatalog.evolution_source(option_id))
	else:
		SfxPlayer.play("progression/power_selected.wav", false)
		_apply_upgrade(option_id)
	_refresh_powers()
	_finish_level_choice()

## Callers run _refresh_powers().
func _apply_upgrade(id: String) -> void:
	if AbilityCatalog.takes_active_slot(id):
		skills[id] = skill_level(id) + 1
	else:
		passives[id] = passive_level(id) + 1
		if id == "vitality":
			player.max_hp += VITALITY_HP
			player.heal(VITALITY_HP)

func _apply_evolution(source: String) -> void:
	if not can_evolve(source):
		return
	evolved.append(source)
	_evolutions_done += 1
	announced.emit("¡Evolución: %s!" % AbilityCatalog.display_name(source, true), GOLD)
	_spawn_burst_fx(player.global_position, 170.0, EmberfallFx.GOLD)
	SfxPlayer.play("progression/fusion_unlocked.wav", false)

const VITALITY_HP := 1 # half a heart per pick
const SKIP_HEAL := 1
const SKIP_GOLD := 5

## Saltar: no pick this level, a small heal and some gold instead.
func skip_level_up() -> void:
	if _choice_locked or GameState.screen != "level_up":
		return
	_choice_locked = true
	call_deferred("_unlock_choice")
	player.heal(SKIP_HEAL)
	GameState.add_gold(SKIP_GOLD)
	_finish_level_choice()

func _finish_level_choice() -> void:
	pending_levels = maxi(0, pending_levels - 1)
	if pending_levels == 0:
		GameState.change_screen("playing")
		GameState.save() # the pick is part of the run from now on
	else:
		_present_level_up()

func _unlock_choice() -> void:
	_choice_locked = false

func reroll_power_choices() -> bool:
	if rerolls <= 0 or GameState.screen != "level_up":
		return false
	rerolls -= 1
	current_level_up_options = _roll_level_up_options()
	return true

## Descartar: that option never comes back this run; its card is replaced
## by a fresh one (evolutions can't be banished).
func banish_option(option_id: String) -> bool:
	if banishes <= 0 or GameState.screen != "level_up" or AbilityCatalog.is_evolution(option_id) or option_id not in current_level_up_options:
		return false
	banishes -= 1
	banished.append(option_id)
	var index := current_level_up_options.find(option_id)
	var replacement := _upgrade_candidates(current_level_up_options)
	if replacement.is_empty():
		current_level_up_options.remove_at(index)
	else:
		current_level_up_options[index] = _weighted_pick(replacement)
	if current_level_up_options.is_empty():
		skip_level_up()
	return true

func _on_player_died() -> void:
	if _revives_left > 0:
		_revive()
		return
	end_run(false)

## Revivir (permanent upgrade): back with half health, a short grace window
## and a shockwave that clears some room.
func _revive() -> void:
	_revives_left -= 1
	player.hp = maxi(1, player.max_hp / 2)
	player.invulnerable = 2.5
	player.queue_redraw()
	announced.emit("¡Reviviste!", GOLD)
	SfxPlayer.play("progression/fusion_unlocked.wav", false)
	_spawn_burst_fx(player.global_position, 200.0, EmberfallFx.GOLD)
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var offset: Vector2 = enemy.global_position - player.global_position
		if offset.length() < 200.0:
			enemy.knockback(offset.normalized() * 600.0)

## Every way a run can end goes through here, so lifetime stats (and the
## ability unlocks they drive) are recorded exactly once.
##
## RUN-RESUME: the snapshot is dropped and every reward is written in one
## save (GameState save batch): a crash can leave either the run still
## pending or the run fully settled, never both and never half-paid.
func end_run(victory: bool) -> void:
	var first_report := not _run_reported
	if first_report:
		_run_reported = true
		GameState.clear_run_snapshot_provider(capture_snapshot)
		GameState.begin_save_batch()
		GameState.clear_run_snapshot(false)
		var stats := _run_report()
		stats["victory"] = victory
		var newly := GameState.record_run(stats)
		for id in newly:
			var kind := "Arma desbloqueada" if AbilityCatalog.is_weapon(id) else "Nueva habilidad"
			announced.emit("¡%s: %s!" % [kind, AbilityCatalog.display_name(id)], GOLD)
		GameState.last_run_summary = {
			"victory": victory, "kills": kills, "level": level, "time": int(elapsed),
			"chests": _chests_opened, "evolutions": _evolutions_done,
			"gold_collected": maxi(0, GameState.gold - _gold_at_start),
			"gems_collected": _dungeon_gems,
			"damage": damage_by_source.duplicate(),
			"skills": skills.duplicate(), "passives": passives.duplicate(), "evolved": evolved.duplicate(),
			"unlocked": newly,
			"loot": GameState.grant_run_loot(_loot),
		}
	GameState.finish_run(victory, reward_kills())
	if first_report:
		GameState.end_save_batch()

## Stats handed to GameState.record_run() when the run ends; also stored in
## the snapshot so abandoning a saved run from the menu reports the same.
func _run_report() -> Dictionary:
	return {
		"kills": reward_kills(), "level": level, "time": int(elapsed),
		"chests": _chests_opened, "evolutions": _evolutions_done,
		"abilities": skills.keys().filter(func(id): return not AbilityCatalog.is_weapon(id)) + passives.keys(), "evolved": evolved.duplicate(),
		"kills_by_type": _kills_by_type.duplicate(),
		"hero": str(GameState.selected_character_id), "frozen": _frozen_count,
		"poison_kills": _poison_kills, "elites": _elite_kills, "clean_time": int(_clean_time),
	}

# --- Run snapshot (RUN-RESUME) ---------------------------------------------------
#
# What is saved: the hero, every field that decides the next pick or the
# result (XP, build, timers, events, counters, loot), enemies (élites, mini-
# boss and boss included), XP/gold orbs, pickups and lingering pools/zones.
# What is not: shots and telegraphs already in the air (weapon/skill
# projectiles, meteors, flasks, boss runes and zones), decor and effects.
# Dropping them can only cost a few hits, never repeat a kill, a drop or an
# event. Persistent ability nodes (orbit, aura, familiars…) are rebuilt
# from the build by _refresh_powers().

## Provider for GameState.save(): {} once the run ended or was handed back.
func capture_snapshot() -> Dictionary:
	if _run_reported or _suspended or not is_instance_valid(player) or player.hp <= 0:
		return {}
	if GameState.screen not in ["playing", "level_up", "paused"]:
		return {}
	var phase := "level_up" if GameState.screen == "level_up" and not current_level_up_options.is_empty() else "playing"
	var saved_enemies: Array = []
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.dead and not enemy.is_queued_for_deletion():
			saved_enemies.append(enemy.to_snapshot())
	# Orbs leave the list only once their value is credited (_on_orb_removed),
	# so every orb still listed is one the profile has not been paid for.
	var saved_orbs: Array = []
	for orb in orbs:
		if is_instance_valid(orb):
			saved_orbs.append(orb.to_snapshot())
	var saved_pickups: Array = []
	for pickup in pickups:
		if is_instance_valid(pickup) and not pickup.collected and not pickup.is_queued_for_deletion():
			saved_pickups.append(pickup.to_snapshot())
	var saved_zones: Array = []
	for child in get_children():
		if (child is EmberfallPoisonPool or child is EmberfallFrostZone) and not child.is_queued_for_deletion():
			saved_zones.append(child.to_snapshot())
	var context := {}
	for key in GameState.current_stage_context:
		var value = GameState.current_stage_context[key]
		context[str(key)] = str(value) if value is StringName else value
	return {
		"version": GameState.RUN_SNAPSHOT_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"phase": phase,
		"context": context,
		"hero": {"id": str(GameState.selected_character_id), "texture": GameState.selected_character_texture, "sprite_folder": GameState.selected_character_sprite_folder},
		"report": _run_report(),
		"loot": _loot.duplicate(true),
		"world": {
			"elapsed": elapsed, "xp": xp, "level": level, "kills": kills, "reward_kills": reward_kills(),
			"spawn_clock": spawn_clock, "spawn_interval": spawn_interval, "next_elite": _next_elite_time,
			"chests": _chests_opened, "evolutions": _evolutions_done, "kills_by_type": _kills_by_type.duplicate(),
			"frozen": _frozen_count, "poison_kills": _poison_kills, "elite_kills": _elite_kills,
			"damage_taken": _damage_taken, "clean_time": _clean_time, "revives_left": _revives_left,
			"events_fired": Array(_events_fired), "skills": skills.duplicate(), "passives": passives.duplicate(),
			"evolved": Array(evolved), "banished": Array(banished), "pending_levels": pending_levels,
			"rerolls": rerolls, "banishes": banishes, "skill_timers": skill_timers.duplicate(),
			"level_options": Array(current_level_up_options), "boss_spawned": boss_spawned,
			"aegis_charges": aegis_charges, "aegis_clock": _aegis_clock,
			"cataclysm_clock": _cataclysm_clock, "empower_clock": _empower_clock, "empowered": _empowered,
			"damage_by_source": damage_by_source.duplicate(), "gold_collected": gold_this_run(),
			"gold_fraction": _gold_fraction, "hero_shield": hero_shield,
			"dungeon_gems": _dungeon_gems, "dungeon_gems_dropped": _dungeon_gems_dropped, "gem_drop_fraction": _gem_drop_fraction,
			"weapon_attacks": _weapon_attack_counts.duplicate(), "autosave_clock": _autosave_clock,
			"equip": _equip.duplicate(), "effects": _effects.keys(), "upgrades": _run_upgrades.duplicate(),
			"bonuses": run_bonuses.duplicate(),
		},
		"player": player.to_snapshot(),
		"enemies": saved_enemies,
		"orbs": saved_orbs,
		"pickups": saved_pickups,
		"zones": saved_zones,
	}

## "Salir" from the pause menu: stores the run and stops capturing so the
## world can be freed. False when there was nothing left to keep.
func suspend() -> bool:
	if _run_reported:
		return false
	GameState.save()
	_suspended = true
	GameState.clear_run_snapshot_provider(capture_snapshot)
	return GameState.has_resumable_run()

func _valid_skill_id(id: String) -> bool:
	return AbilityCatalog.is_active(id) or (AbilityCatalog.is_weapon(id) and AbilityCatalog.weapon_hero(id) != null)

func _valid_level_option(id: String) -> bool:
	if AbilityCatalog.is_evolution(id):
		return can_evolve(AbilityCatalog.evolution_source(id))
	if AbilityCatalog.is_passive(id):
		return passive_level(id) < AbilityCatalog.passive_max_level(id)
	return _valid_skill_id(id) and skill_level(id) < MAX_ABILITY_LEVEL

## Rebuilds the run from GameState.active_run: base fields first, then the
## build's persistent nodes, then the entities, and only at the end the
## screen (paused, or the same level-up choice) so nothing ticks halfway.
func _restore(snapshot: Dictionary) -> void:
	var w := RunSnapshot.dict(snapshot.get("world"))
	player.apply_snapshot(RunSnapshot.dict(snapshot.get("player")))
	elapsed = maxf(0.0, RunSnapshot.f(w.get("elapsed"), 0.0))
	xp = maxi(0, RunSnapshot.i(w.get("xp"), 0))
	level = maxi(1, RunSnapshot.i(w.get("level"), 1))
	# Runs saved before XP became a percentage carry their own level length.
	var old_xp := w.has("xp_needed")
	if old_xp:
		xp = int(XP_PER_LEVEL * float(xp) / maxi(1, RunSnapshot.i(w.get("xp_needed"), 1)))
	xp = mini(xp, XP_PER_LEVEL - 1)
	kills = maxi(0, RunSnapshot.i(w.get("kills"), 0))
	_reward_kills = maxi(kills, RunSnapshot.i(w.get("reward_kills"), kills))
	spawn_clock = maxf(0.0, RunSnapshot.f(w.get("spawn_clock"), 0.0))
	spawn_interval = clampf(RunSnapshot.f(w.get("spawn_interval"), spawn_interval), 0.55, 2.2)
	_next_elite_time = maxf(elapsed, RunSnapshot.f(w.get("next_elite"), elapsed + ELITE_INTERVAL_MIN))
	_chests_opened = maxi(0, RunSnapshot.i(w.get("chests"), 0))
	_evolutions_done = maxi(0, RunSnapshot.i(w.get("evolutions"), 0))
	_kills_by_type = RunSnapshot.int_map(w.get("kills_by_type"))
	_frozen_count = maxi(0, RunSnapshot.i(w.get("frozen"), 0))
	_poison_kills = maxi(0, RunSnapshot.i(w.get("poison_kills"), 0))
	_elite_kills = maxi(0, RunSnapshot.i(w.get("elite_kills"), 0))
	_damage_taken = maxi(0, RunSnapshot.i(w.get("damage_taken"), 0))
	_clean_time = clampf(RunSnapshot.f(w.get("clean_time"), 0.0), 0.0, elapsed)
	_revives_left = maxi(0, RunSnapshot.i(w.get("revives_left"), 0))
	_events_fired.clear()
	for entry in RunSnapshot.list(w.get("events_fired")):
		var index := RunSnapshot.i(entry, -1)
		if index >= 0 and index < WAVE_EVENTS.size() and index not in _events_fired:
			_events_fired.append(index)
	_loot = []
	for drop in RunSnapshot.list(snapshot.get("loot")):
		if drop is Dictionary and not EquipmentCatalog.recipe(str(drop.get("id", ""))).is_empty():
			_loot.append({"id": str(drop["id"]), "rarity": RunSnapshot.s(drop.get("rarity"), "common")})
	run_bonuses = {}
	var saved_bonuses := RunSnapshot.float_map(w.get("bonuses"))
	for id: String in saved_bonuses:
		if CHEST_BONUSES.has(id):
			run_bonuses[id] = maxf(0.0, float(saved_bonuses[id]))
	skills = {}
	var saved_skills := RunSnapshot.int_map(w.get("skills"))
	var initial_weapon := own_weapon_id()
	if _valid_skill_id(initial_weapon):
		skills[initial_weapon] = clampi(int(saved_skills.get(initial_weapon, 1)), 1, MAX_ABILITY_LEVEL)
	for id: String in saved_skills:
		if id != initial_weapon and _valid_skill_id(id) and skills.size() < AbilityCatalog.ACTIVE_SLOTS:
			skills[id] = clampi(int(saved_skills[id]), 1, MAX_ABILITY_LEVEL)
	passives = {}
	var saved_passives := RunSnapshot.int_map(w.get("passives"))
	for saved_id: String in saved_passives:
		# Celeridad became part of Enfriamiento: an older run keeps its levels.
		var id := "cooldown" if saved_id == "haste" else saved_id
		if AbilityCatalog.is_passive(id) and (passives.has(id) or passives.size() < AbilityCatalog.PASSIVE_SLOTS):
			passives[id] = clampi(passive_level(id) + int(saved_passives[saved_id]), 1, AbilityCatalog.passive_max_level(id))
	evolved.clear()
	for id in RunSnapshot.strings(w.get("evolved")):
		if skills.has(id):
			evolved.append(id)
	banished.clear()
	banished.append_array(RunSnapshot.strings(w.get("banished")))
	pending_levels = maxi(0, RunSnapshot.i(w.get("pending_levels"), 0))
	rerolls = maxi(0, RunSnapshot.i(w.get("rerolls"), 0))
	banishes = maxi(0, RunSnapshot.i(w.get("banishes"), 0))
	skill_timers = {}
	var saved_timers := RunSnapshot.float_map(w.get("skill_timers"))
	for id: String in saved_timers:
		if skills.has(id):
			skill_timers[id] = maxf(0.0, float(saved_timers[id]))
	aegis_charges = clampi(RunSnapshot.i(w.get("aegis_charges"), 0), 0, BASTION_MAX_CHARGES)
	_aegis_clock = maxf(0.0, RunSnapshot.f(w.get("aegis_clock"), 0.0))
	_cataclysm_clock = maxf(0.0, RunSnapshot.f(w.get("cataclysm_clock"), 0.0))
	_empower_clock = maxf(0.0, RunSnapshot.f(w.get("empower_clock"), 0.0))
	_empowered = RunSnapshot.b(w.get("empowered"), false)
	damage_by_source = RunSnapshot.int_map(w.get("damage_by_source"))
	_weapon_attack_counts = RunSnapshot.int_map(w.get("weapon_attacks"))
	_autosave_clock = clampf(RunSnapshot.f(w.get("autosave_clock"), 0.0), 0.0, RUN_AUTOSAVE_INTERVAL)
	# The gold picked up so far is already in the profile; keep "+N ORO"
	# right even if the player spent gold in the menu meanwhile.
	_gold_at_start = GameState.gold - maxi(0, RunSnapshot.i(w.get("gold_collected"), 0))
	_dungeon_gems = maxi(0, RunSnapshot.i(w.get("dungeon_gems"), 0))
	_dungeon_gems_dropped = clampi(RunSnapshot.i(w.get("dungeon_gems_dropped"), 0), _dungeon_gems, maxi(_dungeon_gems, dungeon_gem_cap()))
	_gem_drop_fraction = clampf(RunSnapshot.f(w.get("gem_drop_fraction"), 0.0), 0.0, 1.0)
	_gold_fraction = clampf(RunSnapshot.f(w.get("gold_fraction"), 0.0), 0.0, 1.0)
	hero_shield = clampi(RunSnapshot.i(w.get("hero_shield"), 0), 0, HERO_SHIELD_MAX)
	_refresh_powers()
	for entry in RunSnapshot.list(snapshot.get("enemies")):
		if entry is Dictionary:
			_restore_enemy(entry)
	# A boss that was up but is missing from the save comes back instead of
	# leaving a run that can never be won.
	boss_spawned = is_instance_valid(boss)
	if boss_spawned and _arena != null:
		_arena.attach_boss(boss)
	for entry in RunSnapshot.list(snapshot.get("orbs")):
		if entry is Dictionary:
			_restore_orb(entry, old_xp)
	for entry in RunSnapshot.list(snapshot.get("pickups")):
		if entry is Dictionary:
			var kind := RunSnapshot.i(entry.get("kind"), -1)
			if kind >= 0 and kind < EmberfallPickup.Kind.size():
				spawn_pickup(RunSnapshot.v2(entry.get("pos"), player.position), kind)
				pickups.back().apply_snapshot(entry)
	for entry in RunSnapshot.list(snapshot.get("zones")):
		if entry is Dictionary:
			_restore_zone(entry)
	_follow_floor(player.global_position)
	var options: Array[String] = []
	for id in RunSnapshot.strings(w.get("level_options")):
		if _valid_level_option(id) and id not in banished and options.size() < 3:
			options.append(id)
	if str(snapshot.get("phase", "")) == "level_up" or pending_levels > 0:
		pending_levels = maxi(1, pending_levels)
		if options.is_empty():
			_present_level_up()
		else:
			current_level_up_options = options
			GameState.change_screen("level_up")
	else:
		# Back in the run, but paused: the player resumes with a tap once
		# they have their bearings, same as after a focus loss.
		GameState.change_screen("paused")

func _restore_enemy(data: Dictionary) -> void:
	var as_boss := RunSnapshot.b(data.get("boss"), false)
	if as_boss and is_instance_valid(boss):
		return # only one boss per run
	var enemy: EmberfallEnemy
	if as_boss:
		var boss_node := EmberfallBoss.new()
		boss_node.setup(player, 1.0, true)
		boss_node.configure_variant(clampi(RunSnapshot.i(data.get("variant"), _boss_variant_for_chapter()), 0, EmberfallBoss.Variant.size() - 1))
		_dress_boss(boss_node)
		enemy = boss_node
	else:
		enemy = EmberfallEnemy.new()
		enemy.setup(player, 1.0, false, clampi(RunSnapshot.i(data.get("arch"), 0), 0, EmberfallEnemy.Archetype.size() - 1))
		# Stats come from the snapshot; make_elite() would scale them again.
		enemy.elite_tier = clampi(RunSnapshot.i(data.get("elite"), 0), 0, 2)
	enemy.position = RunSnapshot.v2(data.get("pos"), player.position + Vector2(540, 0))
	enemy.apply_snapshot(data)
	enemy.game_ref = self
	if LIGHTING_ENABLED:
		if as_boss:
			enemy.add_child(make_light(220.0, Color(0.55, 0.95, 0.95), 0.7))
		elif enemy.elite_tier > 0:
			enemy.add_child(make_light(150.0, Color("e8b84a") if enemy.elite_tier == 1 else Color("b07cff"), 0.6))
	enemy.tree_exiting.connect(_on_enemy_removed.bind(enemy))
	add_child(enemy)
	enemies.append(enemy)
	if as_boss:
		boss = enemy
		GameState.set_boss_encounter(true)

func _restore_orb(data: Dictionary, old_xp := false) -> void:
	var amount := RunSnapshot.i(data.get("value"), 0)
	if amount <= 0:
		return
	if old_xp and not RunSnapshot.b(data.get("gold"), false):
		# Old gems stored XP points, 10 for a blue one.
		var tier := clampi(RunSnapshot.i(data.get("tier"), 0), 0, 2)
		amount = GEM_TIER_VALUE[tier] if tier > 0 else maxi(1, amount / 10)
	var orb := EmberfallXPOrb.new()
	orb.position = RunSnapshot.v2(data.get("pos"), player.position)
	orb.setup(amount, RunSnapshot.b(data.get("gold"), false), RunSnapshot.i(data.get("tier"), 0), RunSnapshot.b(data.get("gems"), false))
	orb.magnetized = RunSnapshot.b(data.get("mag"), false)
	orb.tree_exiting.connect(_on_orb_removed.bind(orb))
	add_child(orb)
	orbs.append(orb)

func _restore_zone(data: Dictionary) -> void:
	var zone: Node2D
	match str(data.get("kind", "")):
		"pool": zone = preload("res://scripts/components/poison_pool.gd").new()
		"frost": zone = preload("res://scripts/components/frost_zone.gd").new()
		_: return
	zone.position = RunSnapshot.v2(data.get("pos"), player.position)
	zone.game_ref = self
	zone.apply_snapshot(data)
	add_child(zone)

func _on_enemy_removed(enemy: EmberfallEnemy) -> void:
	enemies.erase(enemy)

func _on_orb_removed(orb: EmberfallXPOrb) -> void:
	if orb.collected:
		if orb.is_gems:
			_collect_dungeon_gems(orb.value)
		elif orb.is_gold:
			_collect_coins(orb.value)
		else:
			collect_gem(orb.value)
	orbs.erase(orb)

## A coin is worth 1, so the gold bonuses add up in fractions: what doesn't
## make a whole coin yet waits for the next one.
var _gold_fraction := 0.0

func _collect_coins(coins: int) -> void:
	_gold_fraction += coins * gold_multiplier() * dungeon_gold_multiplier()
	var whole := int(floorf(_gold_fraction + 0.0001))
	_gold_fraction = maxf(0.0, _gold_fraction - whole)
	GameState.add_gold(whole)

func _on_pickup_removed(pickup: EmberfallPickup) -> void:
	pickups.erase(pickup)

func _on_projectile_removed(projectile: EmberfallProjectile) -> void:
	projectiles.erase(projectile)
