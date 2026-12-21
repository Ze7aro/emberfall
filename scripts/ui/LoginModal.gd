extends PanelContainer

const UiTheme := preload("res://scripts/ui/UiTheme.gd")

## Regalo diario: the seven gifts of the week (GameState.LOGIN_REWARDS), the
## ones already claimed, and today's, with a button to take it.

signal closed

const WIDTH := 340.0
const ART := {
	"hourglass": "acelerador_run.png", "coin": "shop/gold_stack.png", "energy": "icons/energy.png",
	"essence": "shop/essence_small.png", "gems": "icons/gem.png",
}
const UNITS := {"hourglass": "reloj ×2", "coin": "monedas", "energy": "energía", "essence": "esencia", "gems": "gemas"}

var _box: VBoxContainer

func _ready() -> void:
	theme = UiTheme.make_theme()
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 0.5; anchor_bottom = 0.5
	offset_left = -WIDTH / 2.0; offset_right = WIDTH / 2.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", UiTheme.kit("panel_modal", UiTheme.panel(UiTheme.BORDER, 6, 4)))
	var margin := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 12)
	add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	margin.add_child(_box)
	_rebuild()
	# Also when a new day starts with the window open.
	GameState.login_changed.connect(_rebuild)

func _rebuild() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	_box.add_child(UiTheme.modal_header("REGALO DIARIO", func(): closed.emit()))
	var claimed := GameState.login_claimed_this_week()
	var today := claimed if GameState.can_claim_login() else -1
	var last := GameState.LOGIN_REWARDS.size() - 1
	var grid := GridContainer.new()
	grid.columns = 3
	_box.add_child(grid)
	for i in last:
		grid.add_child(_day(i, i < claimed, i == today))
	_box.add_child(_day(last, last < claimed, last == today))
	var button := Button.new()
	button.name = "Claim"
	button.custom_minimum_size = Vector2(0, 52)
	button.text = "RECLAMAR" if today >= 0 else "VUELVE MAÑANA"
	button.disabled = today < 0
	UiTheme.apply_primary(button)
	button.pressed.connect(func(): GameState.claim_login())
	_box.add_child(button)

func _day(index: int, claimed: bool, today: bool) -> Control:
	var reward: Dictionary = GameState.LOGIN_REWARDS[index]
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := UiTheme.slot(today, 6)
	if today:
		style.border_color = UiTheme.GOLD
	cell.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.modulate.a = 0.45 if claimed else 1.0
	cell.add_child(column)
	column.add_child(_label("DÍA %d" % (index + 1), 12, UiTheme.GOLD if today else UiTheme.TEXT_MUTED))
	var art := TextureRect.new()
	art.texture = load("res://assets/ui/" + str(ART[reward.kind])) as Texture2D
	art.texture_filter = UiTheme.filter_for(art.texture, 44.0)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(0, 44)
	column.add_child(art)
	column.add_child(_label("RECLAMADO" if claimed else "%d %s" % [int(reward.amount), UNITS[reward.kind]], 13, UiTheme.TEXT))
	return cell

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
