extends Control
class_name RunResultScreen

## End-of-run summary, kept short: time/kills/level, one rewards line, the
## abilities and passives the player had (with each one's share of the damage)
## and the next unlock goal. Reads
## GameState.last_run_summary (game_world.end_run) and
## GameState.last_run_rewards (finish_run).

const UiTheme := preload("res://scripts/ui/UiTheme.gd")

signal retry_pressed
signal home_pressed

const GOLD := Color("ffd166")
const FOOTER_CLEARANCE := 122.0
var victory := false
var _retry: Button
## Tab for testers: how smoothly the run played, to copy and send. Turn off
## before publishing if players shouldn't see it.
const PERFORMANCE_TAB := true
var _tabs: Array[Button] = []
var _pages: Array[Control] = []

func setup(is_victory: bool) -> void:
	victory = is_victory

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.make_theme()
	var bg := ColorRect.new()
	bg.color = UiTheme.BG_DEEP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := UiTheme.background("bg_victoria.png" if victory else "bg_derrota.png", 0.6)
	if art != null:
		add_child(art)
	var accent: Color = UiTheme.ACCENT if victory else UiTheme.DANGER
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Between the top HUD and the navigation footer (both stay visible here).
	card.offset_left = 14; card.offset_right = -14
	card.offset_top = UiTheme.CONTENT_TOP; card.offset_bottom = -FOOTER_CLEARANCE
	card.add_theme_stylebox_override("panel", UiTheme.kit("panel_modal", UiTheme.panel(accent, UiTheme.CORNER, 4)))
	card.self_modulate = Color.WHITE if victory else Color(1.0, 0.8, 0.8)
	add_child(card)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var summary: Dictionary = GameState.last_run_summary
	var rewards: Dictionary = GameState.last_run_rewards
	box.add_child(_label("VICTORIA" if victory else "CAÍSTE", 34, accent))
	var stage_name := str(GameState.last_stage_context.get("name", ""))
	if stage_name != "":
		if str(GameState.last_stage_context.get("type", "")) == "stage":
			stage_name = "CAMPAÑA NORMAL · " + stage_name
		elif HeroicCatalog.is_heroic(GameState.last_stage_context):
			stage_name = "CAMPAÑA HEROICA · " + stage_name
		box.add_child(_label(stage_name, 13, UiTheme.PURPLE))
	var outer := box
	if PERFORMANCE_TAB:
		outer.add_child(_tab_row())
	box = _page(outer)
	box.add_child(_stats_row(summary))
	box.add_child(_label(_rewards_text(summary, rewards), 14, GOLD))
	# Loot, unlocks and abilities scroll when they don't fit (short screens,
	# a big haul), so the buttons below always stay in view.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 10)
	scroll.add_child(details)
	var loot: Array = (summary.get("loot", []) as Array) + (rewards.get("items", []) as Array)
	if not loot.is_empty():
		details.add_child(_loot_row(loot))
	var unlocked: Array = summary.get("unlocked", [])
	if not unlocked.is_empty():
		var names := PackedStringArray()
		for id in unlocked:
			names.append(AbilityCatalog.display_name(str(id)))
		var unlock_label := _label("¡Desbloqueaste: %s!" % ", ".join(names), 14, UiTheme.ACCENT)
		unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(unlock_label)
	details.add_child(_ranking(summary))
	var goal := GameState.next_unlock_goal()
	if not goal.is_empty():
		var goal_label := _label("Próximo: %s (%d/%d)" % [str(goal["text"]), mini(int(goal["current"]), int(goal["target"])), int(goal["target"])], 12, UiTheme.TEXT_MUTED)
		goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(goal_label)
	if PERFORMANCE_TAB:
		_fill_performance(_page(outer), summary)
		_show_tab(0)
	outer.add_child(_buttons())

func _page(outer: VBoxContainer) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)
	outer.add_child(page)
	_pages.append(page)
	return page

func _tab_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for title: String in ["RESUMEN", "RENDIMIENTO"]:
		var tab := Button.new()
		tab.text = title
		tab.custom_minimum_size = Vector2(0, 44)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 14)
		tab.pressed.connect(_show_tab.bind(_tabs.size()))
		row.add_child(tab)
		_tabs.append(tab)
	return row

func _show_tab(index: int) -> void:
	for i in _tabs.size():
		_pages[i].visible = i == index
		for state in ["normal", "hover", "pressed"]:
			_tabs[i].add_theme_stylebox_override(state, UiTheme.slot(i == index, 8))
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			_tabs[i].add_theme_color_override(key, UiTheme.TEXT if i == index else UiTheme.TEXT_MUTED)

func _fill_performance(page: VBoxContainer, summary: Dictionary) -> void:
	var report := EmberfallPerfMonitor.to_text(summary, GameState.last_stage_context)
	if report == "":
		page.add_child(_label("No hay mediciones de esta partida.", 14, UiTheme.TEXT_MUTED))
		return
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var text := _label(report, 13, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	text.name = "PerformanceReport"
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	var copy := Button.new()
	copy.name = "CopyReport"
	copy.text = "COPIAR PARA ENVIAR"
	copy.custom_minimum_size = Vector2(0, 46)
	UiTheme.apply_secondary(copy)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(report)
		copy.text = "COPIADO: PÉGALO EN EL CHAT")
	page.add_child(copy)

## Labels never wrap unless the caller asks: inside rows without a fixed
## width, wrapping squeezes them to one character per line.
func _label(text: String, font_size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _stats_row(summary: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var seconds := int(summary.get("time", 0))
	var cells := [
		["TIEMPO", "%d:%02d" % [seconds / 60, seconds % 60]],
		["BAJAS", str(int(summary.get("kills", 0)))],
		["NIVEL", str(int(summary.get("level", 1)))],
	]
	for cell in cells:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", UiTheme.slot(false, 8))
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 0)
		column.add_child(_label(str(cell[0]), 11, UiTheme.TEXT_MUTED))
		column.add_child(_label(str(cell[1]), 22, UiTheme.TEXT))
		panel.add_child(column)
		row.add_child(panel)
	return row

func _rewards_text(summary: Dictionary, rewards: Dictionary) -> String:
	var gold := int(summary.get("gold_collected", 0)) + int(rewards.get("gold", 0))
	var parts := PackedStringArray(["+%d ORO" % gold])
	var gems := int(summary.get("gems_collected", 0)) + int(rewards.get("gems", 0))
	if gems > 0:
		parts.append("+%d GEMAS" % gems)
	if int(rewards.get("essence", 0)) > 0:
		parts.append("+%d ESENCIA" % int(rewards.get("essence", 0)))
	parts.append("+%d EXP" % int(rewards.get("xp", 0)))
	return "  ·  ".join(parts)

## Equipment found this run (kept even after a defeat), best first.
func _loot_row(loot: Array) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(_label("BOTÍN", 13, UiTheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var items := loot.duplicate()
	items.sort_custom(func(a, b): return EquipmentCatalog.rarity_index(str(a.get("rarity", ""))) > EquipmentCatalog.rarity_index(str(b.get("rarity", ""))))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	box.add_child(row)
	for item in items:
		var slot := EquipmentSlot.new()
		slot.custom_minimum_size = Vector2(44, 44)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.set_item(EquipmentCatalog.icon(item), str(item.get("rarity", "common")), "", false, false, 0)
		row.add_child(slot)
	return box

## The abilities of this run and nothing else, most damage first. Damage from
## other things (bomb, equipment) is left out, so the shares add up to 100 %.
func _ranking(summary: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(_label("TUS HABILIDADES", 13, UiTheme.TEXT_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var skills: Dictionary = summary.get("skills", {})
	var damage: Dictionary = summary.get("damage", {})
	var evolved: Array = summary.get("evolved", [])
	var ids: Array = skills.keys()
	ids.sort_custom(func(a, b): return int(damage.get(a, 0)) > int(damage.get(b, 0)))
	var total := 0
	for id in ids:
		total += int(damage.get(id, 0))
	for id: String in ids:
		box.add_child(_ranking_row(id, int(skills[id]), float(damage.get(id, 0)) / maxf(1.0, float(total)), evolved.has(id)))
	var passives: Dictionary = summary.get("passives", {})
	if not passives.is_empty():
		box.add_child(_passives_row(passives))
	return box

func _passives_row(passives: Dictionary) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 6)
	for id: String in passives:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		cell.add_child(_icon(id, false))
		cell.add_child(_label("NV. %d" % int(passives[id]), 12, UiTheme.TEXT_MUTED))
		row.add_child(cell)
	return row

func _ranking_row(id: String, skill_level: int, share: float, is_evolved: bool) -> Control:
	var color := AbilityCatalog.color(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_icon(id, is_evolved))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	var line := HBoxContainer.new()
	var name_label := _label(AbilityCatalog.display_name(id, is_evolved), 12, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	line.add_theme_constant_override("separation", 8)
	line.add_child(name_label)
	if not is_evolved:
		line.add_child(_label("NV. %d" % skill_level, 12, UiTheme.TEXT_MUTED))
	line.add_child(_label("%d%%" % int(round(share * 100.0)), 12, color, HORIZONTAL_ALIGNMENT_RIGHT))
	column.add_child(line)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = clampf(share, 0.0, 1.0)
	bar.add_theme_stylebox_override("background", UiTheme.bar(UiTheme.BG_SLOT))
	bar.add_theme_stylebox_override("fill", UiTheme.bar(color))
	column.add_child(bar)
	row.add_child(column)
	return row

func _icon(id: String, is_evolved: bool) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(26, 26)
	var texture := AbilityCatalog.icon(id, is_evolved)
	if texture != null:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(icon)
	else:
		var dot := ColorRect.new()
		dot.color = AbilityCatalog.color(id)
		dot.position = Vector2(7, 7)
		dot.size = Vector2(12, 12)
		holder.add_child(dot)
	return holder

func _buttons() -> HBoxContainer:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	var home := Button.new()
	home.text = "VOLVER\nA INICIO"
	home.custom_minimum_size = Vector2(0, 52)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.pressed.connect(func(): home_pressed.emit())
	buttons.add_child(home)
	_retry = Button.new()
	_retry.text = "REINTENTAR\n%d ENERGÍA" % GameState.ENERGY_COST
	_retry.icon = load("res://assets/ui/icons/refresh.png") as Texture2D
	_retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_primary(_retry)
	_retry.custom_minimum_size = Vector2(0, 52)
	_retry.disabled = not GameState.can_start()
	_retry.pressed.connect(func(): retry_pressed.emit())
	buttons.add_child(_retry)
	# Energy can regenerate while this screen is open.
	GameState.energy_changed.connect(_on_energy_changed)
	return buttons

func _on_energy_changed(_energy: int) -> void:
	if is_instance_valid(_retry):
		_retry.disabled = not GameState.can_start()

func _exit_tree() -> void:
	if GameState.energy_changed.is_connected(_on_energy_changed):
		GameState.energy_changed.disconnect(_on_energy_changed)
