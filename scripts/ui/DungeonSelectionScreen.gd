extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")

## "modifier" is a real rule game_world.gd applies during the run (see its
## _dungeon_modifier()/_difficulty_multiplier()/_boss_time()), not flavor
## text — each dungeon plays differently, not just pays out differently.
const DUNGEONS: Array[Dictionary] = [
	# Daily (GameState.is_daily_dungeon): once a day, level 1-6, own theme.
	# "gold_coin_mult": what a coin is worth at level 1; "gem_cap": the most
	# gems a level 1 run drops. Both grow with the level.
	{"id": &"crimson_catacombs", "type": "dungeon", "index": 1, "name": "CATACUMBAS CARMESÍ", "chapter": ChapterCatalog.THEME_LUZ, "daily": true, "loot": "gold", "gold_coin_mult": 15, "gold_reward": 150, "gems_reward": 5, "modifier": "swarm", "modifier_label": "Enjambre: oleadas 30% más frecuentes"},
	{"id": &"obsidian_depths", "type": "dungeon", "index": 2, "name": "PROFUNDIDADES DE OBSIDIANA", "chapter": ChapterCatalog.THEME_VOID, "daily": true, "loot": "gems", "gem_cap": 100, "gold_reward": 220, "gems_reward": 7, "modifier": "hardened", "modifier_label": "Endurecidos: +30% de vida enemiga"},
	# "equipment": élites come twice as often and each drops an item; the boss, several.
	{"id": &"cursed_arsenal", "type": "dungeon", "index": GameState.ARMORY_INDEX, "name": "ARSENAL MALDITO", "chapter": ChapterCatalog.THEME_ARSENAL, "daily": true, "loot": "equipment", "gold_reward": 180, "gems_reward": 6, "modifier": "guards", "modifier_label": "Guardia del arsenal: élites el doble de seguido"},
	{"id": &"withered_sanctum", "type": "dungeon", "index": 3, "name": "SANTUARIO MARCHITO", "chapter": 3, "level": 1, "gold_reward": 300, "gems_reward": 9, "modifier": "reckoning", "modifier_label": "Ajuste de cuentas: enemigos 20% más frecuentes en los últimos 5 minutos"},
]

var _locked_box: VBoxContainer
var _map_selection: Control
var _level_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := UiTheme.background("bg_mazmorras.png", 0.4)
	if backdrop != null:
		add_child(backdrop)
		move_child(backdrop, 0)
	_map_selection = $MapSelection
	_map_selection.set_header("MAZMORRAS", "EXPLORA LA OSCURIDAD. OBTÉN GRANDES RECOMPENSAS.", "mazmorras_header.png")
	_map_selection.start_label = "ENTRAR"
	_map_selection.unlock_check = func(data: Dictionary) -> bool:
		return GameState.is_dungeon_unlocked(int(data.get("index", 1)))
	_map_selection.wait_check = func(data: Dictionary) -> String:
		if GameState.is_daily_dungeon(data) and not GameState.can_enter_dungeon_today(str(data.get("id", ""))):
			return "VUELVE MAÑANA"
		return ""
	_map_selection.subtitle_text = _subtitle
	_map_selection.rewards_text = _rewards
	_map_selection.set_maps(DUNGEONS)
	_map_selection.previous_map_requested.connect(_map_selection.show_previous_map)
	_map_selection.next_map_requested.connect(_map_selection.show_next_map)
	_map_selection.start_map_requested.connect(_on_start_map_requested)

	_locked_box = VBoxContainer.new()
	_locked_box.anchor_left = 0.5; _locked_box.anchor_right = 0.5
	_locked_box.anchor_top = 0.5; _locked_box.anchor_bottom = 0.5
	_locked_box.offset_left = -140; _locked_box.offset_right = 140
	_locked_box.offset_top = -80; _locked_box.offset_bottom = 80
	_locked_box.add_theme_constant_override("separation", 10)
	add_child(_locked_box)

	var lock_icon := TextureRect.new()
	lock_icon.texture = load("res://assets/ui/icons/lock.png")
	lock_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock_icon.custom_minimum_size = Vector2(0, 64)
	_locked_box.add_child(lock_icon)

	var locked_label := Label.new()
	locked_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	locked_label.add_theme_font_size_override("font_size", 18)
	locked_label.add_theme_color_override("font_color", UiTheme.TEXT)
	locked_label.add_theme_color_override("font_outline_color", Color("0a0612"))
	locked_label.add_theme_constant_override("outline_size", 8)
	locked_label.text = "MAZMORRAS BLOQUEADAS\nSe desbloquean al nivel 15 de la cuenta."
	_locked_box.add_child(locked_label)
	_level_label = Label.new()
	_level_label.name = "LevelProgress"
	_level_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED # Already tr()-ed with the numbers.
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.add_theme_font_size_override("font_size", 15)
	_level_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	_level_label.add_theme_color_override("font_outline_color", Color("0a0612"))
	_level_label.add_theme_constant_override("outline_size", 6)
	_locked_box.add_child(_level_label)

	_refresh_lock_state()
	GameState.progress_changed.connect(_refresh_lock_state)
	GameState.level_changed.connect(_refresh_lock_state.unbind(1))

## Dungeons show no level line: the button already says when one is played today.
func _subtitle(_data: Dictionary) -> String:
	return ""

## What a daily run drops at its current level.
func _rewards(data: Dictionary) -> String:
	if not GameState.is_daily_dungeon(data):
		return "Recompensas: %d oro · %d gemas" % [int(data.get("gold_reward", 0)), int(data.get("gems_reward", 0))]
	var loot_multiplier := GameState.dungeon_loot_multiplier(GameState.dungeon_level(str(data.get("id", ""))))
	if str(data.get("loot", "")) == "gems":
		return "Hasta %d gemas en el camino" % int(round(float(data.get("gem_cap", 100)) * loot_multiplier))
	if str(data.get("loot", "")) == "equipment":
		return "Equipo: 1 por élite y %d del jefe" % GameState.armory_boss_items(GameState.dungeon_level(str(data.get("id", ""))))
	var coin := float(data.get("gold_coin_mult", 15)) * loot_multiplier
	return "Cada moneda vale %s de oro" % _number(coin)

## 15 -> "15", 18.75 -> "18,75" (comma in Spanish, point in English).
static func _number(value: float) -> String:
	var text := str(int(value)) if is_equal_approx(value, roundf(value)) else String.num(value, 2)
	return text.replace(".", ",") if TranslationServer.get_locale().begins_with("es") else text

func _refresh_lock_state() -> void:
	var unlocked := GameState.are_dungeons_unlocked()
	_map_selection.visible = unlocked
	_locked_box.visible = not unlocked
	_level_label.text = tr("Tu nivel: %d / %d") % [GameState.level, GameState.DUNGEON_UNLOCK_LEVEL]

func _on_start_map_requested(data: Dictionary) -> void:
	var main_layout := UiTheme.main_layout(self)
	if main_layout:
		main_layout.start_run(data)
