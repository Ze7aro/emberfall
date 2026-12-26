extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")
const DragScroll := preload("res://scripts/ui/DragScroll.gd")

## Progreso: the tree of permanent upgrades bought with gold (UpgradeCatalog),
## three branches side by side (damage, defense, life), and the list of abilities with their unlock goals (AbilityCatalog.UNLOCKS).
## Tapping any tile shows it in the detail panel at the bottom, where the
## purchase happens, so a stray tap while scrolling never spends gold. The
## list scrolls by dragging anywhere, tiles included (DragScroll).

const GOLD := Color("e8b84a")
const COLUMNS := 4
const TILE_SIZE := Vector2(82, 114)
## Tree: gap between branches, their header, and the height of a row (tile,
## level text and room for the lines).
const BRANCH_GAP := 8.0
const BRANCH_HEADER := 24.0
const ROW_HEIGHT := 78.0
const NODE_MAX := 50.0
const LEVEL_HEIGHT := 15.0
const LOCKED := Color("4a3f5c")

var _gold_label: Label
var _upgrade_tree: Control
var _ability_grid: GridContainer
var _ability_note: Label
var _detail_icon: Control
var _detail_title: Label
var _detail_desc: Label
var _detail_button: Button
## "up:<id>" or "ab:<id>".
var _selected := "up:damage"
## Tile button and its resting border color, per key — lets a selection
## change restyle two tiles instead of rebuilding both grids.
var _tiles := {}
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

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_drag = DragScroll.new(scroll)
	add_child(_drag)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)

	column.add_child(UiTheme.section_title("MEJORAS"))
	_upgrade_tree = Control.new()
	_upgrade_tree.mouse_filter = Control.MOUSE_FILTER_PASS
	_upgrade_tree.draw.connect(_draw_branches)
	_upgrade_tree.resized.connect(_layout_tree)
	column.add_child(_upgrade_tree)
	var ability_header := UiTheme.section_title("HABILIDADES")
	_ability_note = Label.new()
	_ability_note.add_theme_font_size_override("font_size", 10)
	_ability_note.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	ability_header.add_child(_ability_note)
	column.add_child(ability_header)
	_ability_grid = UiTheme.icon_grid(COLUMNS)
	column.add_child(_ability_grid)

	root.add_child(_build_detail_panel())

	GameState.gold_changed.connect(func(_v): _refresh())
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
	for branch: Dictionary in UpgradeCatalog.BRANCHES:
		for id: String in branch["nodes"]:
			rows = maxi(rows, int(branch["nodes"][id][1]) + 1)
			_upgrade_tree.add_child(_upgrade_node(id, branch))
	_upgrade_tree.custom_minimum_size.y = BRANCH_HEADER + rows * ROW_HEIGHT
	_layout_tree()
	for child in _ability_grid.get_children():
		child.queue_free()
	var unlocked := 0
	for id in AbilityCatalog.ACTIVES:
		if GameState.is_ability_unlocked(id):
			unlocked += 1
		_ability_grid.add_child(_ability_tile(id))
	_ability_note.text = "%d/%d" % [unlocked, AbilityCatalog.ACTIVES.size()]
	_refresh_detail()

## A tile of the tree: icon inside the shape of its branch and the level
## below. The name and the price are in the detail panel.
func _upgrade_node(id: String, branch: Dictionary) -> Control:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	# PASS: presses that turn into drags must reach the ScrollContainer.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var key := "up:" + id
	button.pressed.connect(_select.bind(key))
	button.draw.connect(_draw_node.bind(button, id, branch))
	var locked := not GameState.is_upgrade_unlocked(id)
	var icon := _icon_node(UpgradeCatalog.icon(id), str(UpgradeCatalog.entry(id)["name"]), 30.0, locked)
	button.add_child(icon)
	_tiles[key] = {"button": button, "icon": icon}
	return button

## Places the tiles for the current width: every branch gets its columns, all
## of the same size.
func _layout_tree() -> void:
	var columns := 0
	for branch: Dictionary in UpgradeCatalog.BRANCHES:
		columns += int(branch["columns"])
	var gaps := BRANCH_GAP * (UpgradeCatalog.BRANCHES.size() - 1)
	var cell := (_upgrade_tree.size.x - gaps) / columns
	var side := minf(cell - 2.0, NODE_MAX)
	var left := 0.0
	for branch: Dictionary in UpgradeCatalog.BRANCHES:
		for id: String in branch["nodes"]:
			if not _tiles.has("up:" + id):
				continue
			var node: Array = branch["nodes"][id]
			var button: Button = _tiles["up:" + id]["button"]
			button.position = Vector2(left + (float(node[0]) + 0.5) * cell - side / 2.0, BRANCH_HEADER + int(node[1]) * ROW_HEIGHT)
			button.size = Vector2(side, side + LEVEL_HEIGHT)
			var icon: Control = _tiles["up:" + id]["icon"]
			icon.position = Vector2.ONE * (side - icon.custom_minimum_size.x) / 2.0
		left += int(branch["columns"]) * cell + BRANCH_GAP
	_upgrade_tree.queue_redraw()

## Square, hexagon or pentagon, filled more the closer it is to done.
func _draw_node(button: Button, id: String, branch: Dictionary) -> void:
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
	if "up:" + id == _selected:
		border = Color.WHITE
		width = 3.0
	button.draw_polyline(shape, border, width, true)
	var text := "MÁX" if level >= max_level else "%d/%d" % [level, max_level]
	var text_color := GOLD if level >= max_level else (UiTheme.TEXT_MUTED if locked else UiTheme.TEXT)
	button.draw_string(UiTheme.bold_font(), Vector2(0, side + LEVEL_HEIGHT - 3.0), tr(text), HORIZONTAL_ALIGNMENT_CENTER, side, 12, text_color)

static func _shape(sides: int, side: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if sides == 4:
		return PackedVector2Array([Vector2(2, 2), Vector2(side - 2, 2), Vector2(side - 2, side - 2), Vector2(2, side - 2)])
	for i in sides:
		points.append(Vector2.ONE * side / 2.0 + Vector2.UP.rotated(TAU * i / sides) * side / 2.0)
	return points

## Branch names and the lines from each tile to the ones it hangs from, in
## the colour of the branch once they lead somewhere open.
func _draw_branches() -> void:
	var font := UiTheme.bold_font()
	var columns := 0
	for branch: Dictionary in UpgradeCatalog.BRANCHES:
		columns += int(branch["columns"])
	var cell := (_upgrade_tree.size.x - BRANCH_GAP * (UpgradeCatalog.BRANCHES.size() - 1)) / columns
	var left := 0.0
	for branch: Dictionary in UpgradeCatalog.BRANCHES:
		var width := int(branch["columns"]) * cell
		_upgrade_tree.draw_string(font, Vector2(left, 14), tr(str(branch["name"])), HORIZONTAL_ALIGNMENT_CENTER, width, 13, branch["color"])
		left += width + BRANCH_GAP
		# Lit lines last, so they cover the dim ones where they meet.
		for pass_lit: bool in [false, true]:
			for id: String in branch["nodes"]:
				var child: Button = _tiles["up:" + id]["button"]
				var to := child.position + Vector2(child.size.x / 2.0, 0)
				for above: String in branch["nodes"][id][2]:
					var lit := GameState.get_upgrade_level(above) > 0
					if lit != pass_lit:
						continue
					var parent: Button = _tiles["up:" + above]["button"]
					var from := parent.position + Vector2(parent.size.x / 2.0, parent.size.y)
					var bend := Vector2(0, (ROW_HEIGHT - parent.size.y) * 0.8)
					var points := PackedVector2Array()
					for i in 13:
						points.append(from.bezier_interpolate(from + bend, to - bend, to, i / 12.0))
					_upgrade_tree.draw_polyline(points, branch["color"] if lit else LOCKED, 3.0 if lit else 2.0, true)

func _ability_tile(id: String) -> Control:
	var open := GameState.is_ability_unlocked(id)
	var footer := "LISTA"
	if not open:
		var progress := GameState.unlock_progress(id)
		footer = "%d/%d" % [mini(int(progress[0]), int(progress[1])), int(progress[1])]
	var border: Color = AbilityCatalog.color(id) if open else LOCKED
	return _tile("ab:" + id, AbilityCatalog.icon(id), AbilityCatalog.display_name(id), footer, border, not open)

func _tile(key: String, icon: Texture2D, title: String, footer: String, border: Color, locked: bool) -> Control:
	var button := Button.new()
	button.custom_minimum_size = TILE_SIZE
	button.focus_mode = Control.FOCUS_NONE
	# PASS: presses that turn into drags must reach the ScrollContainer.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	_tiles[key] = {"button": button, "border": border}
	_style_tile(key)
	button.pressed.connect(_select.bind(key))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 6; box.offset_bottom = -4
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var icon_holder := CenterContainer.new()
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_holder.add_child(_icon_node(icon, title, 54.0, locked))
	box.add_child(icon_holder)
	var name_label := Label.new()
	name_label.text = title
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(TILE_SIZE.x - 8, 0)
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_constant_override("line_spacing", -3)
	name_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED if locked else UiTheme.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	var footer_label := Label.new()
	footer_label.text = footer
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_label.add_theme_font_size_override("font_size", 12)
	footer_label.add_theme_font_override("font", UiTheme.bold_font())
	footer_label.add_theme_color_override("font_color", GOLD if footer == "MÁX" else UiTheme.ACCENT)
	footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(footer_label)
	return button

## Icon, or a tile with the initial while the art doesn't exist yet. Locked
## abilities are shown dimmed with a padlock.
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

func _style_tile(key: String) -> void:
	var tile: Dictionary = _tiles.get(key, {})
	if tile.is_empty() or not is_instance_valid(tile["button"]):
		return
	var button: Button = tile["button"]
	if key.begins_with("up:"):
		button.queue_redraw()
		return
	var style := UiTheme.slot(key == _selected, 4)
	style.border_color = UiTheme.ACCENT if key == _selected else tile["border"]
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)

func _select(key: String) -> void:
	# Lifting the finger after a scroll isn't a tap on the tile below it.
	if _drag.blocks_tap():
		return
	if key == _selected:
		return
	var previous := _selected
	_selected = key
	SfxPlayer.play_ui("ui/ui_select.wav")
	_style_tile(previous)
	_style_tile(key)
	_refresh_detail()

func _refresh_detail() -> void:
	for child in _detail_icon.get_children():
		child.queue_free()
	var id := _selected.substr(3)
	if _selected.begins_with("up:"):
		var entry := UpgradeCatalog.entry(id)
		var level := GameState.get_upgrade_level(id)
		var max_level := UpgradeCatalog.max_level(id)
		_detail_icon.add_child(_icon_node(UpgradeCatalog.icon(id), str(entry["name"]), 52.0, not GameState.is_upgrade_unlocked(id)))
		_detail_title.text = "%s  ·  NV. %d/%d" % [str(entry["name"]).to_upper(), level, max_level]
		_detail_desc.text = str(entry["desc"])
		_detail_button.visible = true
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
	else:
		var open := GameState.is_ability_unlocked(id)
		_detail_icon.add_child(_icon_node(AbilityCatalog.icon(id), AbilityCatalog.display_name(id), 52.0, not open))
		_detail_title.text = AbilityCatalog.display_name(id)
		var requirement: Dictionary = AbilityCatalog.UNLOCKS.get(id, {})
		if open:
			_detail_desc.text = AbilityCatalog.description(id)
		else:
			var progress := GameState.unlock_progress(id)
			_detail_desc.text = "%s\nPara desbloquear: %s (%d/%d)" % [AbilityCatalog.description(id), str(requirement.get("text", "")), mini(int(progress[0]), int(progress[1])), int(progress[1])]
		_detail_button.visible = false

## The upgrades a locked one hangs from that still have no level.
func _missing_text(id: String) -> String:
	var names := GameState.missing_upgrades_for(id).map(func(other): return str(UpgradeCatalog.entry(other)["name"]))
	return "Primero consigue: %s" % ", ".join(names)

func _on_buy_pressed() -> void:
	if not _selected.begins_with("up:"):
		return
	GameState.buy_upgrade(_selected.substr(3))
	_refresh()
