extends PanelContainer

const UiTheme := preload("res://scripts/ui/UiTheme.gd")

signal closed
## Opens the "Créditos y licencias" modal (MainLayout closes this one first).
signal credits_requested
## Starts the tutorial run.
signal tutorial_requested
## Opens the choice between this phone's progress and the cloud's.
signal cloud_choice_requested

const WIDTH := 340.0
## TODO antes de publicar: poner la URL pública de la política de privacidad.
## Mientras esté vacía, el botón "POLÍTICA DE PRIVACIDAD" queda oculto.
const PRIVACY_POLICY_URL := "https://ze7aro.github.io/emberfall-privacy/"

var _joystick_buttons: Array[Button] = []
var _language_buttons: Array[Button] = []
var _quality_buttons: Array[Button] = []

func _ready() -> void:
	theme = UiTheme.make_theme()
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 0.5; anchor_bottom = 0.5
	offset_left = -WIDTH / 2.0; offset_right = WIDTH / 2.0; offset_top = -300; offset_bottom = 300
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_stylebox_override("panel", UiTheme.kit("panel_modal", UiTheme.panel(UiTheme.BORDER, 6, 4)))
	_build()

func _build() -> void:
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	box.add_child(UiTheme.modal_header("CONFIGURACIÓN", func(): closed.emit()))

	# Only the options scroll; the header stays fixed at the top.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)

	body.add_child(UiTheme.section_title("AUDIO", "", UiTheme.GOLD))
	body.add_child(_toggle_row("Música", "Melodías del menú y de combate", GameState.music_enabled, GameState.set_music_enabled))
	body.add_child(_volume_row("MusicVolume", GameState.music_volume, GameState.set_music_volume))
	body.add_child(_toggle_row("Efectos de sonido", "Golpes, habilidades y botones", GameState.effects_enabled, GameState.set_effects_enabled))
	body.add_child(_volume_row("EffectsVolume", GameState.effects_volume, GameState.set_effects_volume, true))

	body.add_child(UiTheme.section_title("JUEGO", "", UiTheme.GOLD))
	body.add_child(_toggle_row("Vibración", "Al recibir daño", GameState.vibration_enabled, GameState.set_vibration_enabled))
	body.add_child(_toggle_row("Menos movimiento", "Reduce temblores y destellos", GameState.reduce_motion, GameState.set_reduce_motion))
	body.add_child(_toggle_row("Estadísticas en la partida", "Lista de tus bonos a la izquierda", GameState.show_run_stats, GameState.set_show_run_stats))
	body.add_child(_toggle_row("Medidor de FPS", "Fluidez y enemigos, abajo a la izquierda", GameState.show_fps, GameState.set_show_fps))
	body.add_child(_quality_row())
	body.add_child(_joystick_row())
	body.add_child(_language_row())
	# Not in the middle of a run (the pause menu doesn't open this window).
	var tutorial := Button.new()
	tutorial.name = "Tutorial"
	tutorial.text = "JUGAR EL TUTORIAL"
	tutorial.custom_minimum_size = Vector2(0, 44)
	UiTheme.apply_secondary(tutorial)
	tutorial.pressed.connect(func(): tutorial_requested.emit())
	body.add_child(tutorial)

	if CloudSave.is_available():
		body.add_child(UiTheme.section_title("PARTIDA EN LA NUBE", "", UiTheme.GOLD))
		body.add_child(_cloud_row())

	body.add_child(UiTheme.section_title("INFORMACIÓN", "", UiTheme.GOLD))
	var credits := Button.new()
	credits.text = "CRÉDITOS Y LICENCIAS"
	credits.custom_minimum_size = Vector2(0, 44)
	UiTheme.apply_secondary(credits)
	credits.pressed.connect(func(): credits_requested.emit())
	body.add_child(credits)

	var privacy := Button.new()
	privacy.text = "POLÍTICA DE PRIVACIDAD"
	privacy.custom_minimum_size = Vector2(0, 44)
	UiTheme.apply_secondary(privacy)
	privacy.pressed.connect(func(): OS.shell_open(PRIVACY_POLICY_URL))
	privacy.visible = PRIVACY_POLICY_URL != ""
	body.add_child(privacy)

	# Reopens Google's ad-consent form; only shown where Google requires it.
	var ad_privacy := Button.new()
	ad_privacy.text = "PRIVACIDAD DE ANUNCIOS"
	ad_privacy.custom_minimum_size = Vector2(0, 44)
	UiTheme.apply_secondary(ad_privacy)
	ad_privacy.pressed.connect(Monetization.show_ad_privacy_options)
	ad_privacy.visible = Monetization.ad_privacy_options_required()
	body.add_child(ad_privacy)

	var version := Label.new()
	version.text = "Emberfall %s" % str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 12)
	version.add_theme_color_override("font_color", Color(UiTheme.TEXT_MUTED, 0.6))
	version.visible = version.text.strip_edges() != "Emberfall"
	body.add_child(version)

var _cloud_label: Label
var _cloud_button: Button

## State of the cloud copy, and the one thing to do about it.
func _cloud_row() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Cloud"
	panel.add_theme_stylebox_override("panel", _row_style())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_cloud_label = Label.new()
	_cloud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cloud_label.custom_minimum_size = Vector2(240, 0)
	_cloud_label.add_theme_font_size_override("font_size", 14)
	_cloud_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(_cloud_label)
	_cloud_button = Button.new()
	_cloud_button.custom_minimum_size = Vector2(0, 44)
	UiTheme.apply_secondary(_cloud_button)
	_cloud_button.pressed.connect(_on_cloud_pressed)
	box.add_child(_cloud_button)
	CloudSave.status_changed.connect(_refresh_cloud)
	_refresh_cloud()
	return panel

func _refresh_cloud() -> void:
	var copied := CloudSave.last_copy_at()
	var text := "Última copia: %s" % CloudSave.local_date(copied) if copied > 0.0 else "Tu progreso se copia solo al volver al menú."
	var action := "SINCRONIZAR AHORA"
	match CloudSave.status:
		CloudSave.Status.SIGNED_OUT:
			text = "Conecta tu cuenta para no perder el progreso si cambias de teléfono."
			action = "CONECTAR CON GOOGLE PLAY"
		CloudSave.Status.SYNCING:
			text = "Sincronizando..."
		CloudSave.Status.CHOICE:
			text = "Hay otra partida en la nube: elige cuál usar."
			action = "ELEGIR PARTIDA"
		CloudSave.Status.ERROR:
			text = "No se pudo sincronizar. Se reintentará solo."
		CloudSave.Status.OUTDATED:
			text = "La copia es de una versión más nueva: actualiza el juego."
	_cloud_label.text = text
	_cloud_button.text = action
	_cloud_button.disabled = CloudSave.status == CloudSave.Status.SYNCING

func _on_cloud_pressed() -> void:
	match CloudSave.status:
		CloudSave.Status.SIGNED_OUT: CloudSave.sign_in()
		CloudSave.Status.CHOICE: cloud_choice_requested.emit()
		_: CloudSave.sync()

## Card row: title + hint on the left, pill switch on the right. The whole
## row is the CheckButton, so any tap on it toggles.
func _toggle_row(title: String, hint: String, value: bool, on_toggle: Callable) -> Control:
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.custom_minimum_size = Vector2(0, 54)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.toggled.connect(on_toggle)
	var row_style := _row_style()
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		toggle.add_theme_stylebox_override(state, row_style)
	var labels := VBoxContainer.new()
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.offset_left = 14.0
	labels.offset_right = -64.0
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_theme_constant_override("separation", -2)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toggle.add_child(labels)
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_font_override("font", UiTheme.bold_font())
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(name_label)
	var hint_label := Label.new()
	hint_label.text = hint
	hint_label.clip_text = true
	hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(hint_label)
	return toggle

## "Volumen" + slider + percent under its switch. Dragging changes the bus
## live; releasing (or a tap) saves. `preview` plays a click then, so the
## effects volume can be judged.
func _volume_row(row_name: String, value: float, setter: Callable, preview := false) -> Control:
	var panel := PanelContainer.new()
	panel.name = row_name
	panel.add_theme_stylebox_override("panel", _row_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var label := Label.new()
	label.text = "Volumen"
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = "Slider"
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = roundf(value * 100.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 34)
	slider.focus_mode = Control.FOCUS_NONE
	_style_slider(slider)
	row.add_child(slider)
	var percent := Label.new()
	percent.custom_minimum_size = Vector2(46, 0)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.add_theme_font_override("font", UiTheme.bold_font())
	percent.add_theme_font_size_override("font_size", 15)
	percent.text = "%d %%" % int(slider.value)
	row.add_child(percent)
	# While dragging only the bus changes; a tap or the release saves.
	var dragging := [false]
	slider.drag_started.connect(func(): dragging[0] = true)
	slider.value_changed.connect(func(v: float):
		percent.text = "%d %%" % int(v)
		setter.call(v / 100.0, not dragging[0])
		if preview and not dragging[0]:
			SfxPlayer.play_ui("ui/ui_select.wav"))
	slider.drag_ended.connect(func(_changed: bool):
		dragging[0] = false
		setter.call(slider.value / 100.0)
		if preview:
			SfxPlayer.play_ui("ui/ui_select.wav"))
	return panel

## Thick rounded track, turquoise fill up to the knob, round light knob.
func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.05, 0.03, 0.1, 0.9)
	track.set_corner_radius_all(6)
	track.content_margin_top = 5.0
	track.content_margin_bottom = 5.0
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = UiTheme.ACCENT
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _knob_texture()
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob)

static var _knob: ImageTexture

static func _knob_texture() -> ImageTexture:
	if _knob != null:
		return _knob
	var size := 26
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size / 2.0 - 0.5, size / 2.0 - 0.5)
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(center)
			var edge := clampf(size / 2.0 - d, 0.0, 1.0)
			var color := Color("0a0612") if d > size / 2.0 - 3.0 else Color("f2ecff")
			image.set_pixel(x, y, Color(color, edge))
	_knob = ImageTexture.create_from_image(image)
	return _knob

## Pixels the combat is drawn with; texts and buttons are always sharp.
func _quality_row() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Quality"
	panel.add_theme_stylebox_override("panel", _row_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var label := Label.new()
	label.text = "Gráficos"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", UiTheme.bold_font())
	label.add_theme_font_size_override("font_size", 17)
	row.add_child(label)
	var options := ["Baja", "Media", "Alta"]
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.custom_minimum_size = Vector2(66, 38)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(_select_quality.bind(i))
		row.add_child(button)
		_quality_buttons.append(button)
	_select_quality(GameState.graphics_quality, false)
	return panel

func _select_quality(index: int, save: bool = true) -> void:
	if save:
		GameState.set_graphics_quality(index)
	_highlight(_quality_buttons, index)

## Joystick size as three segment buttons instead of a dropdown.
func _joystick_row() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _row_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var label := Label.new()
	label.text = "Joystick"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", UiTheme.bold_font())
	label.add_theme_font_size_override("font_size", 17)
	row.add_child(label)
	var options := ["Chico", "Normal", "Grande"]
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.custom_minimum_size = Vector2(66, 38)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(_select_joystick.bind(i))
		row.add_child(button)
		_joystick_buttons.append(button)
	_select_joystick(GameState.joystick_size, false)
	return panel

## Idioma: automático (el del dispositivo), español o inglés. Los nombres de
## los idiomas no se traducen.
func _language_row() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _row_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var label := Label.new()
	label.text = "Idioma"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", UiTheme.bold_font())
	label.add_theme_font_size_override("font_size", 17)
	row.add_child(label)
	var options := ["Auto", "Español", "English"]
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.custom_minimum_size = Vector2(66, 38)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(_select_language.bind(i))
		row.add_child(button)
		_language_buttons.append(button)
	_select_language(Localization.LANGUAGES.find(Localization.language), false)
	return panel

func _select_language(index: int, save: bool = true) -> void:
	index = clampi(index, 0, _language_buttons.size() - 1)
	if save:
		Localization.set_language(Localization.LANGUAGES[index])
	_highlight(_language_buttons, index)

func _select_joystick(index: int, save: bool = true) -> void:
	if save:
		GameState.set_joystick_size(index)
	_highlight(_joystick_buttons, index)

## Marca el botón elegido de un grupo de segmentos.
func _highlight(buttons: Array[Button], index: int) -> void:
	for i in buttons.size():
		var button := buttons[i]
		var active := i == index
		var style := StyleBoxFlat.new()
		style.bg_color = Color("1b6f7a") if active else Color("1a1528")
		style.border_color = UiTheme.ACCENT if active else UiTheme.BORDER_SOFT
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, style)
		var color := UiTheme.PRIMARY_TEXT if active else UiTheme.TEXT_MUTED
		for key in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(key, color)

func _row_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.15, 0.9)
	style.border_color = Color(UiTheme.BORDER_SOFT, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style
