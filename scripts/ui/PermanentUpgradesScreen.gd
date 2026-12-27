extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")
const DragScroll := preload("res://scripts/ui/DragScroll.gd")

## Progreso: the tree of permanent upgrades bought with gold (UpgradeCatalog),
## one tab per branch (damage, defense, healing). Abilities and their unlock
## goals are in the Códex. Tapping any tile shows it in the detail panel at the bottom, where the
## purchase happens, so a stray tap while scrolling never spends gold. The
## list scrolls by dragging anywhere, tiles included (DragScroll).

const GOLD := Color("e8b84a")
## Height of a row (tile, level, name and room for the lines).
const ROW_HEIGHT := 112.0
const TREE_TOP := 6.0
const NODE_MAX := 58.0
const LEVEL_HEIGHT := 15.0
const NAME_HEIGHT := 14.0
const LOCKED := Color("4a3f5c")

var _gold_label: Label
var _upgrade_tree: Control
var _detail_icon: Control
var _detail_title: Label
var _detail_desc: Label
var _detail_button: Button
var _tabs: Array[Button] = []
## Branch on screen; kept while the game is open.
static var _tab := 0
var _selected := ""
## Upgrade id -> {button, icon} of the branch on screen.
var _tiles := {}
var _scroll: ScrollContainer
var _drag: DragScroll

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.make_theme()
	var bg := ColorRect.new(); bg.color = UiTheme.BG_DEEP; bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var art := UiTheme.background("bg_mejoras.png", 0.6)
	if art != null:
		add_child(art)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 15; root.offset_right = -15; root.offset_top = UiTheme.CONTENT_TOP; root.offset_bottom = -124
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	root.add_child(UiTheme.header("PROGRESO", "CRECE. EVOLUCIONA. SOBREVIVE.", 30, "mejoras_header.png"))

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	_gold_label = Label.new()
	_gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gold_label.add_theme_color_override("font_color", GOLD)
	top_row.add_child(_gold_label)
	var codex := Button.new()
	codex.text = "CÓDEX ›"
	codex.custom_minimum_size = Vector2(100, 36)
	codex.add_theme_font_size_override("font_size", 12)
	codex.pressed.connect(_open_codex)
	top_row.add_child(codex)
	root.add_child(top_row)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	for i in UpgradeCatalog.BRANCHES.size():
		var tab := Button.new()
		tab.text = str(UpgradeCatalog.BRANCHES[i]["name"])
		tab.custom_minimum_size = Vector2(0, 44)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_override("font", UiTheme.bold_font())
		tab.add_theme_font_size_override("font_size", 14)
		tab.pressed.connect(_open_tab.bind(i))
		tab_row.add_child(tab)
		_tabs.append(tab)
	root.add_child(tab_row)

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_drag = DragScroll.new(scroll)
	add_child(_drag)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)

	_upgrade_tree = Control.new()
	_upgrade_tree.mouse_filter = Control.MOUSE_FILTER_PASS
	_upgrade_tree.draw.connect(_draw_lines)
	_upgrade_tree.resized.connect(_layout_tree)
	column.add_child(_upgrade_tree)
	root.add_child(_build_detail_panel())

	GameState.gold_changed.connect(func(_v): _refresh())
	_open_tab(_tab)

func _branch() -> Dictionary:
	return UpgradeCatalog.BRANCHES[_tab]

func _open_tab(index: int) -> void:
	if index != _tab:
		SfxPlayer.play_ui("ui/ui_select.wav")
	_tab = clampi(index, 0, UpgradeCatalog.BRANCHES.size() - 1)
	_selected = str(_branch()["nodes"].keys()[0])
	_scroll.scroll_vertical = 0
	for i in _tabs.size():
		var color: Color = UpgradeCatalog.BRANCHES[i]["color"]
		var active := i == _tab
		var style := StyleBoxFlat.new()
		style.bg_color = UiTheme.BG_DEEP.lerp(color, 0.32 if active else 0.08)
		style.border_color = color if active else color.darkened(0.5)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		for state in ["normal", "hover", "pressed"]:
			_tabs[i].add_theme_stylebox_override(state, style)
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			_tabs[i].add_theme_color_override(state, Color.WHITE if active else color)
	_refresh()

func _open_codex() -> void:
	var main_layout := UiTheme.main_layout(self)
	if main_layout:
		main_layout.navigate_to(&"codex")

func _build_detail_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 118)
	panel.add_theme_stylebox_override("panel", UiTheme.kit("panel_modal", UiTheme.panel(UiTheme.ACCENT, UiTheme.CORNER, 3)))
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)
	_detail_icon = CenterContainer.new()
	_detail_icon.custom_minimum_size = Vector2(56, 56)
	row.add_child(_detail_icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 3)
	row.add_child(text)
	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 14)
	text.add_child(_detail_title)
	_detail_desc = Label.new()
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.add_theme_font_size_override("font_size", 11)
	_detail_desc.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	text.add_child(_detail_desc)
	_detail_button = Button.new()
	_detail_button.custom_minimum_size = Vector2(0, 34)
	_detail_button.add_theme_font_size_override("font_size", 12)
	UiTheme.apply_primary_flat(_detail_button)
	_detail_button.pressed.connect(_on_buy_pressed)
	text.add_child(_detail_button)
	return panel

func _refresh() -> void:
	_gold_label.text = "ORO DISPONIBLE: %s" % UiTheme.amount_text(GameState.gold)
	_tiles.clear()
	for child in _upgrade_tree.get_children():
		child.queue_free()
	var rows := 0
	var nodes: Dictionary = _branch()["nodes"]
	for id: String in nodes:
		rows = maxi(rows, int(nodes[id][1]) + 1)
		_upgrade_tree.add_child(_upgrade_node(id))
	_upgrade_tree.custom_minimum_size.y = TREE_TOP + rows * ROW_HEIGHT
	_layout_tree()
	_refresh_detail()

## A tile of the tree: icon inside the shape of its branch and the level
## and the name below. The effect and the price are in the detail panel.
func _upgrade_node(id: String) -> Control:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	# PASS: presses that turn into drags must reach the ScrollContainer.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(_select.bind(id))
	button.draw.connect(_draw_node.bind(button, id))
	var locked := not GameState.is_upgrade_unlocked(id)
	var icon := _icon_node(UpgradeCatalog.icon(id), str(UpgradeCatalog.entry(id)["name"]), 36.0, locked)
	button.add_child(icon)
	_tiles[id] = {"button": button, "icon": icon}
	return button

## Places the tiles for the current width.
func _layout_tree() -> void:
	var nodes: Dictionary = _branch()["nodes"]
	var cell := _upgrade_tree.size.x / int(_branch()["columns"])
	var side := minf(cell - 2.0, NODE_MAX)
	for id: String in nodes:
		if not _tiles.has(id):
			continue
		var button: Button = _tiles[id]["button"]
		button.position = Vector2((float(nodes[id][0]) + 0.5) * cell - side / 2.0, TREE_TOP + int(nodes[id][1]) * ROW_HEIGHT)
		button.size = Vector2(side, side + LEVEL_HEIGHT + NAME_HEIGHT)
		var icon: Control = _tiles[id]["icon"]
		icon.position = Vector2.ONE * (side - icon.custom_minimum_size.x) / 2.0
	_upgrade_tree.queue_redraw()

## Square, hexagon or pentagon, filled more the closer it is to done.
func _draw_node(button: Button, id: String) -> void:
	var branch := _branch()
	var level := GameState.get_upgrade_level(id)
	var max_level := UpgradeCatalog.max_level(id)
	var locked := not GameState.is_upgrade_unlocked(id)
	var affordable := not locked and level < max_level and GameState.gold >= UpgradeCatalog.cost(id, level)
	var color: Color = branch["color"]
	var side := button.size.x
	var shape := _shape(int(branch["sides"]), side)
	var strength := 0.62 if level >= max_level else (0.38 if level > 0 else 0.12)
	button.draw_colored_polygon(shape, UiTheme.BG_DEEP.lerp(color, 0.05 if locked else strength))
	shape.append(shape[0])
	var border := color.darkened(0.6) if locked else (color if level > 0 or affordable else color.darkened(0.35))
	var width := 2.0
	if level >= max_level:
		border = GOLD
	if id == _selected:
		border = Color.WHITE
		width = 3.0
	button.draw_polyline(shape, border, width, true)
	var text := "MÁX" if level >= max_level else "%d/%d" % [level, max_level]
	var text_color := GOLD if level >= max_level else (UiTheme.TEXT_MUTED if locked else UiTheme.TEXT)
	button.draw_string(UiTheme.bold_font(), Vector2(0, side + LEVEL_HEIGHT - 3.0), tr(text), HORIZONTAL_ALIGNMENT_CENTER, side, 12, text_color)
	# The name may be wider than the tile: it gets the whole column.
	var room := _upgrade_tree.size.x / int(branch["columns"]) - 4.0
	var title := tr(str(UpgradeCatalog.entry(id)["name"]))
	var font := UiTheme.bold_font()
	var font_size := 12
	while font_size > 9 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	button.draw_string(font, Vector2((side - room) / 2.0, side + LEVEL_HEIGHT + NAME_HEIGHT - 3.0), title, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, UiTheme.TEXT_MUTED if locked else UiTheme.TEXT)

static func _shape(sides: int, side: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if sides == 4:
		return PackedVector2Array([Vector2(2, 2), Vector2(side - 2, 2), Vector2(side - 2, side - 2), Vector2(2, side - 2)])
	for i in sides:
		points.append(Vector2.ONE * side / 2.0 + Vector2.UP.rotated(TAU * i / sides) * side / 2.0)
	return points

## The lines from each tile to the ones it hangs from, in the colour of the
## branch once they lead somewhere open.
func _draw_lines() -> void:
	var nodes: Dictionary = _branch()["nodes"]
	# Lit lines last, so they cover the dim ones where they meet.
	for pass_lit: bool in [false, true]:
		for id: String in nodes:
			if not _tiles.has(id):
				continue
			var child: Button = _tiles[id]["button"]
			var to := child.position + Vector2(child.size.x / 2.0, 0)
			for above: String in nodes[id][2]:
				var lit := GameState.get_upgrade_level(above) > 0
				if lit != pass_lit:
					continue
				var parent: Button = _tiles[above]["button"]
				var from := parent.position + Vector2(parent.size.x / 2.0, parent.size.y)
				var bend := Vector2(0, (ROW_HEIGHT - parent.size.y) * 0.8)
				var points := PackedVector2Array()
				for i in 13:
					points.append(from.bezier_interpolate(from + bend, to - bend, to, i / 12.0))
				_upgrade_tree.draw_polyline(points, _branch()["color"] if lit else LOCKED, 3.0 if lit else 2.0, true)

## Icon, or a tile with the initial while the art doesn't exist yet. Locked
## ones are shown dimmed with a padlock.
func _icon_node(icon: Texture2D, title: String, side: float, locked: bool) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(side, side)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon:
		var rect := TextureRect.new()
		rect.texture = icon
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if locked:
			rect.modulate = Color(0.35, 0.32, 0.42)
		holder.add_child(rect)
	else:
		var tile := Panel.new()
		tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tile.add_theme_stylebox_override("panel", UiTheme.slot(false, 0))
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tile)
		var initial := Label.new()
		initial.text = title.substr(0, 1).to_upper()
		initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		initial.add_theme_font_size_override("font_size", int(side * 0.45))
		initial.add_theme_color_override("font_color", UiTheme.TEXT_MUTED if locked else UiTheme.ACCENT)
		initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(initial)
	if locked:
		var lock := TextureRect.new()
		lock.texture = load("res://assets/ui/icons/lock.png") as Texture2D
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.offset_left = -11; lock.offset_right = 11; lock.offset_top = -11; lock.offset_bottom = 11
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lock)
	return holder

func _select(id: String) -> void:
	# Lifting the finger after a scroll isn't a tap on the tile below it.
	if _drag.blocks_tap():
		return
	if id == _selected:
		return
	_selected = id
	SfxPlayer.play_ui("ui/ui_select.wav")
	for tile: Dictionary in _tiles.values():
		tile["button"].queue_redraw()
	_refresh_detail()

func _refresh_detail() -> void:
	for child in _detail_icon.get_children():
		child.queue_free()
	var id := _selected
	var entry := UpgradeCatalog.entry(id)
	var level := GameState.get_upgrade_level(id)
	var max_level := UpgradeCatalog.max_level(id)
	_detail_icon.add_child(_icon_node(UpgradeCatalog.icon(id), str(entry["name"]), 52.0, not GameState.is_upgrade_unlocked(id)))
	_detail_title.text = "%s  ·  NV. %d/%d" % [str(entry["name"]).to_upper(), level, max_level]
	_detail_desc.text = str(entry["desc"])
	if level >= max_level:
		_detail_button.text = "NIVEL MÁXIMO"
		_detail_button.disabled = true
	elif not GameState.is_upgrade_unlocked(id):
		_detail_desc.text += "\n" + _missing_text(id)
		_detail_button.text = "BLOQUEADA"
		_detail_button.disabled = true
	else:
		var cost := UpgradeCatalog.cost(id, level)
		_detail_button.text = "MEJORAR  ·  %d ORO" % cost
		_detail_button.disabled = GameState.gold < cost

## The upgrades a locked one hangs from that still have no level.
func _missing_text(id: String) -> String:
	var names := GameState.missing_upgrades_for(id).map(func(other): return str(UpgradeCatalog.entry(other)["name"]))
	return "Primero consigue: %s" % ", ".join(names)

func _on_buy_pressed() -> void:
	GameState.buy_upgrade(_selected)
	_refresh()
