extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var map_selection := $MapSelection
	var backdrop := UiTheme.background("bg_inicio.png", 0.4)
	if backdrop != null:
		add_child(backdrop)
		move_child(backdrop, 0)
	map_selection.start_label = "JUGAR"
	map_selection.show_rewards = false
	map_selection.energy_cost = GameState.ENERGY_COST
	map_selection.enable_hero()
	# Room for the shortcut row under the HUD.
	map_selection.add_theme_constant_override("margin_top", int(UiTheme.CONTENT_TOP) + 76)
	if GameState.has_resumable_run():
		_build_resume_card()
	map_selection.unlock_check = func(data: Dictionary) -> bool:
		return GameState.is_scenario_unlocked(data)
	map_selection.cleared_check = func(data: Dictionary) -> bool:
		var index := int(data.get("index", 1))
		return GameState.is_heroic_cleared(index) if HeroicCatalog.is_heroic(data) else GameState.is_stage_cleared(index)
	map_selection.blocked_text = func(data: Dictionary) -> String:
		var index := int(data.get("index", 1))
		return HeroicCatalog.locked_text(index) if HeroicCatalog.is_heroic(data) else ChapterCatalog.locked_text(index)
	# Always opens on the furthest stage unlocked, not on the first one.
	GameState.showing_heroic = GameState.showing_heroic and GameState.is_heroic_open()
	_show_campaign(GameState.showing_heroic, GameState.current_heroic_stage() if GameState.showing_heroic else GameState.last_unlocked_stage())
	map_selection.previous_map_requested.connect(map_selection.show_previous_map)
	map_selection.next_map_requested.connect(map_selection.show_next_map)
	map_selection.start_map_requested.connect(_on_start_map_requested)
	_build_missions_side()

## RUN-RESUME: the saved run, between the left column of shortcuts and the
## two on the right, so the stage card below keeps all its room (its column
## has ~28 px to spare at 390×844). Shows where it was left and REANUDAR; abandoning goes through
## the confirmations of JUGAR ("ABANDONAR Y JUGAR") or of the run's pause.
func _build_resume_card() -> void:
	var summary := GameState.resumable_run_summary()
	var card := PanelContainer.new()
	card.name = "ResumeCard"
	card.theme = UiTheme.make_theme()
	var style := UiTheme.panel(UiTheme.GOLD, 10, 2)
	style.bg_color = Color(0.07, 0.05, 0.13, 0.94)
	style.content_margin_left = 8; style.content_margin_right = 8
	style.content_margin_top = 5; style.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", style)
	# From the left column to just before Avisos (the right pair is right-anchored).
	card.anchor_left = 0.0; card.anchor_right = 1.0
	card.offset_left = SIDE_MARGIN + SIDE_SIZE + 12.0; card.offset_right = -(SIDE_MARGIN + SIDE_STEP + SIDE_SIZE + 10.0)
	card.offset_top = SIDE_TOP; card.offset_bottom = SIDE_TOP + 72.0
	add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	card.add_child(column)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	column.add_child(info)
	var title := Label.new()
	title.text = ("Heroica · %s" if str(summary.get("type", "")) == HeroicCatalog.TYPE else "%s") % str(summary.get("name", "")) if str(summary.get("name", "")) != "" else "PARTIDA EN CURSO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	info.add_child(title)
	var seconds := int(summary.get("time", 0))
	var clock := Label.new()
	clock.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	clock.add_theme_font_size_override("font_size", 11)
	clock.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	info.add_child(clock)
	var resume := Button.new()
	resume.name = "ResumeButton"
	resume.text = "REANUDAR"
	resume.custom_minimum_size = Vector2(0, 44)
	resume.size_flags_vertical = Control.SIZE_EXPAND_FILL
	resume.add_theme_font_size_override("font_size", 15)
	UiTheme.apply_primary(resume)
	resume.pressed.connect(func():
		var main_layout := UiTheme.main_layout(self)
		if main_layout and main_layout.has_method("resume_run"):
			main_layout.resume_run()
	)
	column.add_child(resume)

## Floating shortcuts just under the HUD: Regalo, Misiones and Runa in a
## column on the left; Avisos and Ajustes in a row on the right, with Mapa and
## Tutorial (until it is won) under them. Both sides start at the same height.
const SIDE_TOP := UiTheme.CONTENT_TOP - 34.0
const SIDE_SIZE := 50.0
const SIDE_MARGIN := 16.0
## Horizontal step on the right row; vertical step on the left column (the
## caption hangs 18 px under each ring).
const SIDE_STEP := 58.0
const SIDE_ROW_STEP := 72.0

func _build_missions_side() -> void:
	var top := SIDE_TOP
	_side_button(Vector2(SIDE_MARGIN + SIDE_STEP, top), "res://assets/ui/icons/mail.png", "Avisos", func():
		var main_layout := UiTheme.main_layout(self)
		if main_layout:
			main_layout.open_modal(&"notifications")
			GameState.mark_notifications_read()
	, func() -> bool: return GameState.unread_notification_count() > 0, GameState.notifications_changed, true)
	_side_button(Vector2(SIDE_MARGIN, top + SIDE_ROW_STEP), "res://assets/ui/icons/missions.png", "Misiones", func():
		var main_layout := UiTheme.main_layout(self)
		if main_layout:
			main_layout.open_modal(&"missions")
	, func() -> bool: return GameState.has_claimable_missions(), GameState.missions_changed)
	_side_button(Vector2(SIDE_MARGIN, top), "res://assets/ui/icons/engranajes.png", "Ajustes", func():
		var main_layout := UiTheme.main_layout(self)
		if main_layout:
			main_layout.open_modal(&"settings")
	, func() -> bool: return false, GameState.notifications_changed, true)

	_side_button(Vector2(SIDE_MARGIN, top), "res://assets/ui/icons/gift.png", "Regalo", func():
		var main_layout := UiTheme.main_layout(self)
		if main_layout:
			main_layout.open_modal(&"login")
	, GameState.can_claim_login, GameState.login_changed)
	_side_button(Vector2(SIDE_MARGIN, top + SIDE_ROW_STEP), "res://assets/ui/icons/map.png", "Mapa", _open_campaign_map
	, func() -> bool: return false, GameState.notifications_changed, true)
	# Until it's won once (that's when it pays); later it's in Ajustes.
	if not GameState.has_won_tutorial():
		_side_button(Vector2(SIDE_MARGIN, top + 2.0 * SIDE_ROW_STEP), "res://assets/mejoras/sabiduria.png", "Tutorial", func():
			_on_start_map_requested(preload("res://scripts/data/tutorial_run.gd").MAP)
		, func() -> bool: return true, GameState.notifications_changed, true)
	var side := _side_button(Vector2(SIDE_MARGIN, top + 2.0 * SIDE_ROW_STEP), "res://assets/ui/acelerador_run.png", "Runa", _open_hourglass
	, func() -> bool: return false, GameState.notifications_changed)
	var caption: Label = side.get_node("Caption")
	var ring: StyleBoxFlat = (side.get_node("Ring") as Panel).get_theme_stylebox("panel")
	# How many are left, or the countdown while one is running.
	var refresh := func() -> void:
		var left := GameState.hourglass_seconds_left()
		caption.text = "%02d:%02d" % [left / 60, left % 60] if left > 0 else "Runa (%d)" % GameState.hourglasses
		caption.add_theme_color_override("font_color", UiTheme.GOLD if left > 0 else UiTheme.TEXT)
		ring.border_color = Color(UiTheme.GOLD, 1.0) if left > 0 else Color(UiTheme.GOLD, 0.6)
		ring.bg_color = Color(0.34, 0.22, 0.05, 0.92) if left > 0 else Color(0.06, 0.04, 0.12, 0.85)
	refresh.call()
	GameState.hourglass_changed.connect(refresh)
	side.tree_exiting.connect(func(): GameState.hourglass_changed.disconnect(refresh))

## The whole campaign at a glance; the stage tapped there is shown here.
func _open_campaign_map() -> void:
	var main_layout := UiTheme.main_layout(self)
	if main_layout:
		main_layout.open_modal(&"campaign_map", func(index: int, heroic: bool): _show_campaign(heroic, index))

## Fills the stage card with one campaign, open on `index`.
func _show_campaign(heroic: bool, index: int) -> void:
	GameState.showing_heroic = heroic
	$MapSelection.start_subtitle = "Campaña heroica" if heroic else "Campaña normal"
	$MapSelection.set_maps(_build_stages(heroic), index - 1)

## Asks before using an hourglass; without any, offers the way to the shop.
func _open_hourglass() -> void:
	var main_layout := UiTheme.main_layout(self)
	if main_layout == null:
		return
	var payload := {
		"title": "RUNA DE ACELERACIÓN",
		"lines": ["Con la runa, la campaña corre ×2: cada partida", "dura la mitad y rinde lo mismo, a velocidad normal.", "Dura 20 minutos, aunque salgas del juego.", "No afecta a las mazmorras."],
		"cancel": "VOLVER",
		"friendly": true,
	}
	if GameState.hourglasses <= 0:
		payload["lines"].append("No tienes ninguno.")
		payload["confirm"] = "IR A LA TIENDA"
		payload["on_confirm"] = func(): main_layout.navigate_to(&"shop")
	else:
		payload["lines"].append("Tienes %d." % GameState.hourglasses)
		payload["confirm"] = "SUMAR 20 MINUTOS" if GameState.hourglass_seconds_left() > 0 else "USAR"
		payload["on_confirm"] = func():
			if GameState.use_hourglass():
				SfxPlayer.play_ui("economy/purchase_success.wav")
	main_layout.open_modal(&"confirm", payload)

func _side_button(at: Vector2, icon_path: String, caption_text: String, on_press: Callable, has_news: Callable, changed: Signal, on_right := false) -> Control:
	var side := Control.new()
	side.name = caption_text + "Side"
	add_child(side)
	if on_right:
		# Anchored to the right edge so it follows any screen width.
		side.anchor_left = 1.0
		side.anchor_right = 1.0
		side.offset_left = -at.x - 50.0
		side.offset_right = -at.x
		side.offset_top = at.y
		side.offset_bottom = at.y + 50.0
	else:
		side.position = at
		side.size = Vector2(50, 50)
	var ring := Panel.new()
	ring.name = "Ring"
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0.06, 0.04, 0.12, 0.85)
	ring_style.border_color = Color(UiTheme.GOLD, 0.6)
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(25)
	ring_style.shadow_color = Color(0, 0, 0, 0.5)
	ring_style.shadow_size = 4
	ring.add_theme_stylebox_override("panel", ring_style)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(ring)
	var caption := Label.new()
	caption.name = "Caption"
	caption.text = caption_text
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(-10, 50)
	caption.size = Vector2(70, 18)
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", UiTheme.TEXT)
	caption.add_theme_color_override("font_outline_color", Color("07060d"))
	caption.add_theme_constant_override("outline_size", 4)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(caption)
	var icon := TextureRect.new()
	icon.texture = load(icon_path) as Texture2D
	icon.texture_filter = UiTheme.filter_for(icon.texture, SIDE_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 10
	icon.offset_right = -10
	icon.offset_top = 10
	icon.offset_bottom = -10
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(icon)
	# "Something new" marker: a plain red dot on the shortcut's corner.
	var badge := Panel.new()
	var dot := StyleBoxFlat.new()
	dot.bg_color = UiTheme.DANGER
	dot.border_color = Color("ffe3e3")
	dot.set_border_width_all(2)
	dot.set_corner_radius_all(8)
	badge.add_theme_stylebox_override("panel", dot)
	badge.size = Vector2(14, 14)
	badge.position = Vector2(side.size.x - 13.0, 0.0)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(badge)
	badge.visible = has_news.call()
	# The signal lives on an autoload, so disconnect when the badge goes away;
	# otherwise the lambda keeps firing after leaving Home and hits a freed node.
	var refresh := func(_a = null):
		if is_instance_valid(badge):
			badge.visible = has_news.call()
	changed.connect(refresh)
	badge.tree_exiting.connect(func():
		if changed.is_connected(refresh):
			changed.disconnect(refresh))
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = caption_text
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(on_press)
	side.add_child(button)
	return side

func _build_stages(heroic := false) -> Array[Dictionary]:
	var stages: Array[Dictionary] = []
	for i in GameState.STAGE_COUNT:
		var index := i + 1
		var chapter := ChapterCatalog.chapter_of_stage(index)
		stages.append({
			"id": StringName("stage_%02d" % index),
			"type": "stage",
			"index": index,
			"name": ChapterCatalog.stage_name(index),
			"chapter": chapter,
			# Shown as "Capítulo N · Nivel S": the sub-chapter inside the chapter.
			"level": ChapterCatalog.subchapter_of_stage(index),
			# Stage card art: the chapter's own floor, so it shows where you'll fight.
			"gold_reward": 40 + index * 20,
			"gems_reward": 1 + index / 2,
		})
		if heroic:
			stages[-1].merge({"id": StringName("heroic_%02d" % index), "type": HeroicCatalog.TYPE, "accent": HeroicCatalog.COLOR.to_html(false),
				"modifier_label": HeroicCatalog.rules_text(index)}, true)
	return stages

func _on_start_map_requested(data: Dictionary) -> void:
	var main_layout := UiTheme.main_layout(self)
	if main_layout:
		main_layout.start_run(data)
