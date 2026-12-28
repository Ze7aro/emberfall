extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")
const TutorialRun := preload("res://scripts/data/tutorial_run.gd")

signal route_changed(route_id: StringName)
signal modal_opened(modal_id: StringName)
signal modal_closed(modal_id: StringName)

var current_route: StringName = &"home"
var current_screen: Node
var modal_host: Control
var content_host: Control
var active_modal: Control
var navigation_footer: Node
var hud_layer: CanvasLayer
var top_hud: TopHud

var _active_modal_content: Control
var _active_game: Node
var _active_game_ui: Node
## Holds the world when the graphics quality is below Alta; null otherwise.
var _world_view: EmberfallWorldView
var _starting_run := false
## Art and sounds of the run in progress: held so the boss or an enemy type
## that shows up late is already in memory. Released when the run ends.
var _run_resources: Array[Resource] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Editor/debug builds start every session with full energy for testing.
	if OS.is_debug_build() and GameState.energy < GameState.MAX_ENERGY:
		GameState.energy = GameState.MAX_ENERGY
		GameState.energy_changed.emit(GameState.energy)
		GameState.save()
	# Shared dark backdrop: screens without their own background
	# (Mazmorras) would otherwise show the engine's default gray.
	var backdrop := EmberBackdrop.new(); backdrop.name = "Backdrop"; add_child(backdrop)
	content_host = Control.new(); content_host.name = "ContentHost"; content_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(content_host)

	hud_layer = CanvasLayer.new(); hud_layer.name = "HudLayer"; hud_layer.layer = 10; add_child(hud_layer)

	top_hud = preload("res://scenes/ui/TopHud.tscn").instantiate() as TopHud; top_hud.name = "TopHud"; top_hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); top_hud.offset_bottom = UiTheme.HUD_HEIGHT; hud_layer.add_child(top_hud)
	_wire_top_hud()

	navigation_footer = preload("res://scenes/ui/NavigationFooter.tscn").instantiate(); navigation_footer.name = "NavigationFooter"; navigation_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); navigation_footer.offset_top = -112
	# Five footer destinations; missions open from the home shortcut. Each
	# button loads its own three-state art (see NavigationFooter.STATE_ART).
	hud_layer.add_child(navigation_footer)
	navigation_footer.navigation_requested.connect(func(_index: int, route_id: StringName): navigate_to(route_id))

	var modal_layer := CanvasLayer.new(); modal_layer.name = "ModalLayer"; modal_layer.layer = 20; add_child(modal_layer)
	modal_host = Control.new(); modal_host.name = "ModalHost"; modal_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); modal_host.mouse_filter = Control.MOUSE_FILTER_IGNORE; modal_layer.add_child(modal_host)

	GameState.screen_changed.connect(_on_game_screen_changed)
	get_tree().node_added.connect(_on_node_added)
	navigate_to(&"home")
	if GameState.can_claim_login():
		open_modal(&"login")
	if _notice_after_reload != "":
		_show_toast(_notice_after_reload)
		_notice_after_reload = ""
	GameClock.connection_needed.connect(func():
		if not is_instance_valid(_active_game):
			_show_toast("Conéctate a internet para recibir los premios de hoy."))
	CloudSave.can_sync = func(): return not (is_instance_valid(_active_game) or _starting_run or _cloud_choice_open)
	CloudSave.notice.connect(_show_toast)
	CloudSave.profile_replaced.connect(_on_profile_replaced)
	CloudSave.choice_needed.connect(func():
		_cloud_choice_waiting = true
		_offer_cloud_choice())
	modal_closed.connect(func(_id):
		_cloud_choice_open = false
		_offer_cloud_choice.call_deferred())

## Another phone left a different progress in the cloud: asks which one to
## keep, as soon as nothing else is open. Back leaves it for later.
var _cloud_choice_waiting := false
var _cloud_choice_open := false # no sync meanwhile: it could change under the player

func _offer_cloud_choice() -> void:
	if not _cloud_choice_waiting or has_open_modal() or is_instance_valid(_active_game) or _starting_run:
		return
	if CloudSave.status == CloudSave.Status.CHOICE:
		open_modal(&"cloud_choice")
	else:
		_cloud_choice_waiting = false

func _cloud_choice_modal() -> Control:
	_cloud_choice_waiting = false
	_cloud_choice_open = true
	var lines: Array[String] = ["Hay dos partidas distintas.", "La que no elijas se reemplaza.", "", "EN LA NUBE"]
	lines.append_array(_progress_lines(CloudSave.choice_summary()))
	lines.append_array(["Guardada: %s" % CloudSave.local_date(CloudSave.choice_saved_at()), "", "EN ESTE TELÉFONO"])
	lines.append_array(_progress_lines(GameState.progress_summary()))
	if GameState.has_resumable_run():
		lines.append("y una partida a medias")
	return _confirm_modal({
		"title": "¿CUÁL QUIERES USAR?", "lines": lines, "friendly": true,
		"confirm": "USAR LA DE LA NUBE", "on_confirm": CloudSave.choose_cloud,
		"cancel": "USAR LA DE ESTE TELÉFONO", "on_cancel": CloudSave.choose_phone,
	})

static func _progress_lines(summary: Dictionary) -> Array[String]:
	var number := func(key: String) -> int:
		var value = summary.get(key, 0)
		return int(value) if value is int or value is float else 0
	var stage: int = number.call("stage")
	var first := "Nivel %d" % number.call("level")
	if stage > 0:
		first += " · Mapa %d-%d" % [ChapterCatalog.chapter_of_stage(stage), ChapterCatalog.subchapter_of_stage(stage)]
	return [first, "%d oro · %d gemas" % [number.call("gold"), number.call("gems")]]

static var _notice_after_reload := ""

## Rebuilds the whole menu from the new progress. The notice shown now goes
## away with this scene, so the next one repeats it.
func _on_profile_replaced() -> void:
	if get_tree().current_scene == self:
		_notice_after_reload = "Progreso recuperado de la nube."
		get_tree().reload_current_scene.call_deferred()

## Auto-pauses combat when the app loses focus or the OS suspends it (phone
## call, home button, app switch, notification shade) — otherwise a long
## background gap gets processed as a single huge delta on resume (enemies
## piling up, a surprise multi-hit death) instead of just picking up where
## the player left off. Never auto-resumes on focus/return: that's always an
## explicit tap, same as manually unpausing.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(_active_game) and GameState.screen == "playing":
			GameState.change_screen("paused")
		# The OS may kill a backgrounded app without warning: flush progress
		# (with a run going, this also stores its snapshot — RUN-RESUME).
		if what == NOTIFICATION_APPLICATION_PAUSED or is_instance_valid(_active_game):
			GameState.save()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Desktop window closed mid-run: the run stays resumable.
		GameState.save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button (quit_on_go_back is off in project.godot).
		if not _handle_back():
			GameState.save()
			get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _handle_back():
		get_viewport().set_input_as_handled()

## Back/Escape: close a modal, toggle pause in a run, or return to Inicio.
## False when there is nothing left to go back to (Inicio with
## no modal nor stage sheet).
func _handle_back() -> bool:
	if has_open_modal():
		close_active_modal()
		return true
	if is_instance_valid(_active_game):
		if GameState.screen == "playing":
			SfxPlayer.play_ui("ui/pause.wav")
			GameState.change_screen("paused")
		elif GameState.screen == "paused":
			SfxPlayer.play_ui("ui/resume.wav")
			GameState.change_screen("playing")
		return true
	if current_route != &"home":
		navigate_to(&"home")
		return true
	if is_instance_valid(current_screen) and current_screen.has_method("handle_back"):
		return current_screen.handle_back()
	return false

func _wire_top_hud() -> void:
	top_hud.set_level(GameState.level)
	top_hud.set_experience(GameState.experience, GameState.experience_to_next)
	top_hud.set_energy(GameState.energy, GameState.MAX_ENERGY)
	top_hud.set_energy_countdown(GameState.seconds_until_next_energy())
	top_hud.set_gold(GameState.gold)
	top_hud.set_gems(GameState.gems)

	GameState.level_changed.connect(top_hud.set_level)
	GameState.experience_changed.connect(top_hud.set_experience)
	GameState.energy_changed.connect(func(value: int): top_hud.set_energy(value, GameState.MAX_ENERGY))
	GameState.energy_countdown_changed.connect(top_hud.set_energy_countdown)
	GameState.gold_changed.connect(top_hud.set_gold)
	GameState.gems_changed.connect(top_hud.set_gems)

	top_hud.shop_pressed.connect(func(): navigate_to(&"shop"))
	top_hud.profile_pressed.connect(func(): open_modal(&"profile"))
	top_hud.settings_pressed.connect(func(): open_modal(&"settings"))

## Every icon or sprite that appears in the menus (not in a run) gets the
## smooth/crisp treatment once its owner has finished setting it up.
func _on_node_added(node: Node) -> void:
	if not (node is TextureRect or node is Button or node is AnimatedSprite2D or node is Sprite2D):
		return
	if is_instance_valid(_active_game) and _active_game.is_ancestor_of(node):
		return
	if is_instance_valid(_active_game_ui) and _active_game_ui.is_ancestor_of(node):
		return
	if not is_ancestor_of(node):
		return
	_smooth_if_alive.call_deferred(node.get_instance_id())

## By id: a window rebuilt in the same frame may already be gone.
static func _smooth_if_alive(id: int) -> void:
	var node := instance_from_id(id) as Node
	if node != null:
		UiTheme.smooth(node)

func navigate_to(route_id: StringName) -> void:
	if route_id == current_route and is_instance_valid(current_screen): return
	close_active_modal()
	if is_instance_valid(current_screen): current_screen.queue_free()
	current_screen = _screen_for(route_id)
	content_host.add_child(current_screen); current_route = route_id
	top_hud.set_settings_button_visible(route_id != &"home")
	# Inicio's map covers the whole screen: nothing to draw behind it.
	$Backdrop.visible = route_id != &"home"
	if navigation_footer.has_method("select_by_id"): navigation_footer.select_by_id(route_id)
	route_changed.emit(route_id)

func _screen_for(route_id: StringName) -> Node:
	match route_id:
		&"home": return preload("res://scenes/screens/HomeScreen.tscn").instantiate()
		&"character": return _character_equipment_screen(&"character")
		&"inventory": return _character_equipment_screen(&"inventory")
		&"missions": return preload("res://scenes/screens/MissionsScreen.tscn").instantiate()
		&"dungeons": return preload("res://scenes/screens/DungeonSelectionScreen.tscn").instantiate()
		&"upgrades": return preload("res://scenes/screens/PermanentUpgradesScreen.tscn").instantiate()
		&"shop": return preload("res://scenes/screens/ShopScreen.tscn").instantiate()
		&"codex":
			var codex: Control = preload("res://scripts/ui/CodexScreen.gd").new()
			codex.connect("back_requested", func(): navigate_to(&"upgrades"))
			return codex
		_: return _placeholder_screen(route_id)

func _character_equipment_screen(section: StringName) -> Control:
	var screen := preload("res://scenes/ui/CharacterEquipmentScreen.tscn").instantiate() as Control
	screen.set("initial_section", str(section))
	return screen

func _placeholder_screen(route_id: StringName) -> Control:
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new(); bg.texture = load("res://assets/ui/backgrounds/background.png"); bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); screen.add_child(bg)
	var label := Label.new(); label.text = str(route_id).to_upper(); label.set_anchors_and_offsets_preset(Control.PRESET_CENTER); label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.add_theme_font_size_override("font_size", 28); label.add_theme_color_override("font_color", UiTheme.ACCENT); screen.add_child(label)
	return screen

func open_modal(modal_id: StringName, payload: Variant = null) -> void:
	if is_instance_valid(active_modal): return
	var blocker := ColorRect.new(); blocker.color = Color(0, 0, 0, 0.72); blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); blocker.mouse_filter = Control.MOUSE_FILTER_STOP; modal_host.add_child(blocker)
	var content := _modal_for(modal_id, payload)
	if content:
		modal_host.add_child(content)
		_animate_modal_in(content, blocker)
		if content.has_signal("closed"): content.closed.connect(close_active_modal)
		if content.has_signal("settings_requested"):
			content.settings_requested.connect(func():
				close_active_modal()
				open_modal(&"settings")
			)
		if content.has_signal("cloud_choice_requested"):
			content.cloud_choice_requested.connect(func():
				close_active_modal()
				open_modal(&"cloud_choice")
			)
		if content.has_signal("tutorial_requested"):
			content.tutorial_requested.connect(func():
				close_active_modal()
				start_run(TutorialRun.MAP)
			)
		if content.has_signal("credits_requested"):
			content.credits_requested.connect(func():
				close_active_modal()
				open_modal(&"credits")
			)
	active_modal = blocker
	_active_modal_content = content
	modal_opened.emit(modal_id)

## Short pop-in: the veil fades and the panel grows from 92 % with a soft
## overshoot, so modals feel like they open instead of just appearing.
func _animate_modal_in(content: Control, blocker: Control) -> void:
	if GameState.reduce_motion:
		return
	blocker.modulate.a = 0.0
	content.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(content):
		return
	var target := content
	# Full-rect wrappers (Misiones) animate their panel, not the whole screen.
	if content.get_child_count() > 0 and content.size == modal_host.size and content.get_child(0) is Control:
		var first := content.get_child(0) as Control
		if first is PanelContainer:
			target = first
	target.pivot_offset = target.size * 0.5
	target.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(blocker, "modulate:a", 1.0, 0.14)
	tween.tween_property(content, "modulate:a", 1.0, 0.14)
	tween.tween_property(target, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _modal_for(modal_id: StringName, payload: Variant = null) -> Control:
	match modal_id:
		&"confirm": return _confirm_modal(payload if payload is Dictionary else {})
		&"cloud_choice": return _cloud_choice_modal()
		&"profile": return preload("res://scenes/ui/ProfileModal.tscn").instantiate()
		&"settings": return preload("res://scenes/ui/SettingsModal.tscn").instantiate()
		&"credits": return preload("res://scenes/ui/CreditsModal.tscn").instantiate()
		&"notifications": return preload("res://scenes/ui/NotificationsModal.tscn").instantiate()
		&"missions": return _missions_modal()
		&"login": return preload("res://scripts/ui/LoginModal.gd").new()
		_: return null

func _missions_modal() -> Control:
	var screen := preload("res://scenes/screens/MissionsScreen.tscn").instantiate()
	screen.set("modal_mode", true)
	return screen

func close_active_modal() -> void:
	if is_instance_valid(_active_modal_content): _active_modal_content.queue_free(); _active_modal_content = null
	if not is_instance_valid(active_modal): return
	active_modal.queue_free(); active_modal = null; modal_closed.emit(&"active")

func has_open_modal() -> bool: return is_instance_valid(active_modal)

## Centered yes/no panel. payload: {title, lines: Array[String], confirm,
## cancel, on_confirm / on_cancel: Callable, friendly: true when confirming loses nothing}. Lines are separate labels (no autowrap, see
## ui.gd's pause confirmation) and must fit 300 px.
func _confirm_modal(payload: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.theme = UiTheme.make_theme()
	panel.add_theme_stylebox_override("panel", UiTheme.kit("panel_modal", UiTheme.panel(UiTheme.PURPLE, UiTheme.CORNER, 4)))
	panel.anchor_left = 0.5; panel.anchor_right = 0.5; panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -165; panel.offset_right = 165
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := Label.new()
	title.text = str(payload.get("title", ""))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiTheme.PURPLE)
	box.add_child(title)
	for line in payload.get("lines", []):
		var label := Label.new()
		label.text = str(line)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		box.add_child(label)
	var confirm := Button.new()
	confirm.text = str(payload.get("confirm", "ACEPTAR"))
	confirm.custom_minimum_size = Vector2(0, 52)
	var friendly := bool(payload.get("friendly", false))
	if friendly:
		UiTheme.apply_primary(confirm)
	else:
		confirm.add_theme_color_override("font_color", UiTheme.DANGER)
	var on_confirm: Callable = payload.get("on_confirm", Callable())
	confirm.pressed.connect(func():
		close_active_modal()
		if on_confirm.is_valid():
			on_confirm.call()
	)
	box.add_child(confirm)
	var cancel := Button.new()
	cancel.text = str(payload.get("cancel", "CANCELAR"))
	cancel.custom_minimum_size = Vector2(0, 52)
	if not friendly:
		UiTheme.apply_primary(cancel)
	var on_cancel: Callable = payload.get("on_cancel", Callable())
	cancel.pressed.connect(func():
		close_active_modal()
		if on_cancel.is_valid():
			on_cancel.call()
	)
	box.add_child(cancel)
	# Height from the content, centered on any screen size.
	panel.ready.connect(func():
		var height := panel.get_combined_minimum_size().y
		panel.offset_top = -height / 2.0
		panel.offset_bottom = height / 2.0
	)
	return panel

## RUN-RESUME: a new run while another one is saved asks first; confirming
## settles the saved one as a defeat (GameState.forfeit_pending_run).
func start_run(map_data: Dictionary) -> void:
	if is_instance_valid(_active_game) or _starting_run:
		return
	# A new player is offered the tutorial before their first run.
	if not GameState.tutorial_completed and not _tutorial_offered and not TutorialRun.is_tutorial(map_data) and not GameState.has_resumable_run():
		_tutorial_offered = true
		open_modal(&"confirm", {
			"title": "¿PRIMERA VEZ?",
			"lines": ["Juega el tutorial: 5 minutos para", "aprender a evolucionar tu arma.", "No gasta energía y tiene premio."],
			"confirm": "JUGAR EL TUTORIAL", "friendly": true,
			"on_confirm": func(): start_run(TutorialRun.MAP),
			"cancel": "SALTARLO",
			"on_cancel": func(): start_run(map_data),
		})
		return
	if GameState.has_resumable_run():
		var summary := GameState.resumable_run_summary()
		open_modal(&"confirm", {
			"title": "¿NUEVA PARTIDA?",
			"lines": ["Tienes una partida guardada:", "%s · %s" % [str(summary.get("name", "")), _clock_text(int(summary.get("time", 0)))], "Si empiezas otra, se abandona", "y cuenta como derrota."],
			"confirm": "ABANDONAR Y JUGAR",
			"cancel": "VOLVER",
			"on_confirm": func():
				GameState.forfeit_pending_run()
				_start_new_run(map_data),
		})
		return
	_start_new_run(map_data)

var _tutorial_offered := false

static func _clock_text(seconds: int) -> String:
	return "%02d:%02d" % [seconds / 60, seconds % 60]

## Rebuilds Inicio so the saved-run card appears or goes away.
func _refresh_home() -> void:
	if current_route != &"home":
		return
	if is_instance_valid(current_screen):
		current_screen.queue_free()
	current_screen = null
	navigate_to(&"home")

## Continues the saved run: no energy, no begin_stage(), no new hero weapon
## or opening enemies — game_world rebuilds it from the snapshot.
func resume_run() -> void:
	if is_instance_valid(_active_game) or _starting_run:
		return
	var snapshot := GameState.prepare_resume()
	if snapshot.is_empty():
		_show_toast("La partida guardada no se pudo recuperar.")
		_refresh_home()
		return
	_launch_world(snapshot)

func _start_new_run(map_data: Dictionary) -> void:
	# Guards against a double-tap (or any other stray repeat call) re-entering
	# this while a run is already active — without it, energy could be spent
	# twice and a second, orphaned game_world would keep running in the
	# background and could grant its own victory/defeat reward later.
	if is_instance_valid(_active_game) or _starting_run:
		return
	# Editor/debug builds top energy up so testing never gets blocked;
	# exported releases keep the real cost.
	var free := TutorialRun.is_tutorial(map_data)
	if OS.is_debug_build() and not free and not GameState.can_start():
		GameState.energy = GameState.MAX_ENERGY
		GameState.energy_changed.emit(GameState.energy)
		_show_toast("[debug] Energía recargada")
	if not free and not GameState.can_start():
		_show_toast("Sin energía: necesitas %d y tienes %d.\nSe recarga con el tiempo o en la Tienda." % [GameState.ENERGY_COST, GameState.energy])
		SfxPlayer.play_ui("economy/purchase_failed.wav")
		return
	if not GameState.begin_stage(map_data):
		_show_toast("Ese mapa todavía está bloqueado.")
		return
	if not GameState.start_run():
		return
	_launch_world({})

## Shared by a new run and a resumed one (`snapshot` not empty).
func _launch_world(snapshot: Dictionary) -> void:
	close_active_modal()
	if is_instance_valid(current_screen): current_screen.queue_free(); current_screen = null
	hud_layer.visible = false
	# The menu backdrop shares the world's canvas: the run camera would shift
	# it over a quarter of the floor, so it's hidden for the whole run.
	$Backdrop.visible = false
	# Warm the run's real resources through the threaded loader; the loading
	# screen only becomes visible if something is actually still loading.
	_starting_run = true
	var loading := preload("res://scripts/ui/LoadingScreen.gd").new()
	loading.setup(_run_resource_paths())
	content_host.add_child(loading)
	await loading.finished
	_run_resources = loading.resources
	# One enemy type per frame: measuring its pictures is slow the first time.
	var chapter := int(GameState.current_stage_context.get("chapter", 1))
	for folder in EmberfallEnemy.ART_FOLDERS:
		if not EmberfallEnemy.has_walk_art(folder, chapter):
			EmberfallEnemy.walk_art(folder, chapter)
			await get_tree().process_frame
	SfxPlayer.warm_run_sounds()
	loading.queue_free()
	_starting_run = false
	_active_game = load("res://scripts/game_world.gd").new()
	_active_game.restore_snapshot = snapshot
	if EmberfallWorldView.needed(GameState.graphics_quality):
		_world_view = EmberfallWorldView.new()
		_world_view.setup(GameState.graphics_quality)
		content_host.add_child(_world_view)
		_world_view.viewport.add_child(_active_game)
	else:
		content_host.add_child(_active_game)
	_active_game_ui = load("res://scripts/ui.gd").new()
	content_host.add_child(_active_game_ui)
	_active_game_ui.setup(_active_game)
	_active_game_ui.suspend_requested.connect(_suspend_run)

## "GUARDAR Y SALIR": the world stores its snapshot and is freed; Inicio then
## shows the saved-run card. Nothing is reported or rewarded here.
func _suspend_run() -> void:
	if not is_instance_valid(_active_game):
		return
	var kept: bool = _active_game.suspend()
	_active_game.queue_free()
	_drop_world_view()
	if is_instance_valid(_active_game_ui): _active_game_ui.queue_free()
	_active_game = null; _active_game_ui = null
	_run_resources = []
	GameState.set_boss_encounter(false)
	GameState.return_hero()
	GameState.change_screen("menu")
	hud_layer.visible = true
	$Backdrop.visible = true
	current_screen = null
	current_route = &""
	navigate_to(&"home")
	if kept:
		_show_toast("Partida guardada.\nPuedes reanudarla desde Inicio.")

## Short message over everything that fades out on its own.
func _show_toast(text: String) -> void:
	var toast := Label.new()
	toast.text = text
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.anchor_left = 0.5; toast.anchor_right = 0.5; toast.anchor_top = 0.5; toast.anchor_bottom = 0.5
	toast.offset_left = -170; toast.offset_right = 170; toast.offset_top = -30; toast.offset_bottom = 30
	toast.add_theme_font_size_override("font_size", 15)
	toast.add_theme_color_override("font_color", UiTheme.TEXT)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.04, 0.12, 0.92)
	box.border_color = UiTheme.DANGER
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(10)
	toast.add_theme_stylebox_override("normal", box)
	add_child(toast)
	var tween := toast.create_tween()
	tween.tween_interval(2.2)
	tween.tween_property(toast, "modulate:a", 0.0, 0.5)
	tween.tween_callback(toast.queue_free)

func _run_resource_paths() -> Array[String]:
	var paths: Array[String] = [
		"res://scripts/game_world.gd", "res://scripts/ui.gd", "res://scripts/components/player.gd",
		"res://assets/personajes/enemigos/generico.png",
	]
	var folder := str(GameState.selected_character_sprite_folder)
	if folder != "":
		var base := "%s/%s" % [CharacterAnimations.BASE_DIR, folder]
		for dir in ["right", "left"]:
			for i in 3:
				paths.append("%s/walk_%s_%02d.png" % [base, dir, i])
		for i in 2:
			paths.append("%s/attack_%02d.png" % [base, i])
	var chapter := int(GameState.current_stage_context.get("chapter", 1))
	for path in EmberfallEnemy.chapter_art_paths(chapter) + EmberfallBoss.chapter_art_paths(chapter) + SfxPlayer.run_paths():
		if path not in paths:
			paths.append(path)
	return paths

func _on_game_screen_changed(value: String) -> void:
	if value == "victory" or value == "defeat":
		_end_run(value == "victory")

func _drop_world_view() -> void:
	if is_instance_valid(_world_view): _world_view.queue_free()
	_world_view = null

func _end_run(victory: bool) -> void:
	if is_instance_valid(_active_game): _active_game.queue_free()
	_drop_world_view()
	if is_instance_valid(_active_game_ui): _active_game_ui.queue_free()
	_active_game = null; _active_game_ui = null
	_run_resources = []
	hud_layer.visible = true
	$Backdrop.visible = true
	current_screen = _result_screen(victory)
	content_host.add_child(current_screen)
	current_route = &"result"
	if navigation_footer.has_method("select_by_id"): navigation_footer.select_by_id(&"home")

func _result_screen(victory: bool) -> Control:
	var screen := RunResultScreen.new()
	screen.setup(victory)
	screen.retry_pressed.connect(func(): start_run(GameState.last_stage_context))
	screen.home_pressed.connect(func(): navigate_to(&"home"))
	return screen
