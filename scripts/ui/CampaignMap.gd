extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")

## Mapa de campaña, la pantalla de Inicio: una isla flotante por capítulo y un
## camino que une las 15 etapas. Se arrastra, se acerca (dos dedos, rueda o
## botones) y al tocar una etapa se abre su ficha, con el botón JUGAR
## (`play_requested`); tocar fuera la cierra. De lejos solo se ven los capítulos.
## La campaña heroica (HeroicCatalog) usa el mismo mundo teñido de rojo;
## se elige en la ficha de la etapa, desde que se supera el capítulo 1. El arte sale de tools/make_world_map.py.

signal play_requested(stage_index: int, heroic: bool)

const ART := "res://assets/mundo/mapa/"
const SKY := Color("0b0c1a")
## Tamaño de una isla en el mundo (su arte, al doble) y dónde va cada una.
const ISLE_SIZE := Vector2(540, 430)
const ISLES: Array[Vector2] = [Vector2(20, 1240), Vector2(450, 965), Vector2(20, 690), Vector2(450, 415), Vector2(20, 140)]
## Etapas y jefe dentro de la isla: las de la izquierda y las de la derecha.
## make_world_map.py deja libres estos lugares.
const STOPS_LEFT: Array[Vector2] = [Vector2(330, 315), Vector2(170, 235), Vector2(330, 165)]
const STOPS_RIGHT: Array[Vector2] = [Vector2(200, 315), Vector2(370, 235), Vector2(210, 165)]
const BOSS_LEFT := Vector2(448, 218)
const BOSS_RIGHT := Vector2(95, 218)
const BOSS_HEIGHT := 132.0
const PLAQUE := Vector2(270, 378)
## Parte del mundo con islas (y sus carteles).
const BOUNDS := Rect2(0, 145, 1010, 1590)
const MAX_ZOOM := 1.7
## Por debajo de este acercamiento solo se ven los capítulos.
const FAR_ZOOM := 0.5
const TAP_SLOP := 9.0
const SHEET_GAP := 8.0
const LOCKED_SHADER := "shader_type canvas_item;
void fragment() {
	float gray = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(vec3(gray), COLOR.rgb, 0.3) * 0.42;
}"
const ROAD_COLORS := {"Superada": Color("ffe2a0"), "Siguiente": Color("42d8e8"), "Disponible": Color("42d8e8"), "Bloqueada": Color("8f89a6")}
const STATE_COLORS := {"Superada": UiTheme.GOLD, "Siguiente": UiTheme.ACCENT, "Disponible": UiTheme.ACCENT, "Bloqueada": UiTheme.TEXT_MUTED}
const STATE_ICONS := {"Superada": "check.png", "Siguiente": "espada.png", "Disponible": "espada.png", "Bloqueada": "lock.png"}
const HEROIC_SKY := Color("1a080c")
const HEROIC_TINT := Color(1.0, 0.7, 0.68)

## Lo que tapan arriba el HUD y abajo la barra de navegación.
var top_inset := 0.0
var bottom_inset := 0.0
## De lejos, lo que se deja libre además (izquierda y arriba) para los accesos.
var far_inset := Vector2.ZERO
## Qué campaña se ve.
var heroic := false

var _selected := 1
var _zoom := 1.0
var _origin := Vector2.ZERO # dónde cae el (0, 0) del mundo dentro de _area
var _area: Control
var _world: Control
var _labels: Control
var _here: Label
var _tags: Array[Button] = []
var _plaques: Array[Button] = []
var _zoom_box: VBoxContainer
var _sheet: PanelContainer
var _sheet_open := false
var _sheet_style: StyleBoxFlat
var _sheet_code: Label
var _sheet_state: Label
var _sheet_name: Label
var _sheet_boss: Label
var _sheet_rules: Label
var _sheet_prize: Label
var _play: Button
var _cost: Control
var _previous: Button
var _next: Button
var _tween: Tween
var _touches := {} # dedo -> posición en _area
var _travel := 0.0

func _ready() -> void:
	theme = UiTheme.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heroic = heroic and GameState.is_heroic_open()
	_build()

func _build() -> void:
	var sky := ColorRect.new()
	sky.color = HEROIC_SKY if heroic else SKY
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	_area = Control.new()
	_area.name = "MapArea"
	_area.clip_contents = true
	_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.gui_input.connect(_on_map_input)
	add_child(_area)
	_build_world()
	if top_inset > 0.0:
		_build_veil()
	_build_zoom_buttons()
	_build_sheet()
	_select(_current_stage())
	_area.resized.connect(_show_chapter_of_selected.bind(false))
	_show_chapter_of_selected(false)

func _show_chapter_of_selected(animate := true) -> void:
	_show_chapter(ChapterCatalog.chapter_of_stage(_selected), animate)

## Cambia de campaña: el mundo se arma de nuevo con su progreso.
func show_campaign(value: bool) -> void:
	if value == heroic:
		return
	heroic = value
	GameState.showing_heroic = value
	if _tween != null:
		_tween.kill()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_sheet_open = false
	_tags.clear(); _plaques.clear(); _touches.clear()
	_build()

# --- Datos ------------------------------------------------------------------

## La que toca jugar (la última cuando ya se superaron todas).
func _current_stage() -> int:
	if heroic:
		return GameState.current_heroic_stage()
	return clampi(GameState.highest_stage_cleared + 1, 1, ChapterCatalog.STAGE_COUNT)

func _is_cleared(index: int) -> bool:
	return GameState.is_heroic_cleared(index) if heroic else GameState.is_stage_cleared(index)

func _is_unlocked(index: int) -> bool:
	return GameState.is_heroic_unlocked(index) if heroic else GameState.is_stage_unlocked(index)

## En heroica puede haber una abierta por capítulo: solo la primera es la
## "Siguiente", las demás están "Disponible".
func stage_state(index: int) -> String:
	if _is_cleared(index):
		return "Superada"
	if not _is_unlocked(index):
		return "Bloqueada"
	return "Siguiente" if index == _current_stage() else "Disponible"

static func stage_position(index: int) -> Vector2:
	var chapter := ChapterCatalog.chapter_of_stage(index)
	var stops := STOPS_LEFT if chapter % 2 == 1 else STOPS_RIGHT
	return ISLES[chapter - 1] + stops[ChapterCatalog.subchapter_of_stage(index) - 1]

func _cleared_in(chapter: int) -> int:
	if heroic:
		return GameState.heroic_cleared_in(chapter)
	return clampi(GameState.highest_stage_cleared - (chapter - 1) * ChapterCatalog.SUBCHAPTERS, 0, ChapterCatalog.SUBCHAPTERS)

func _is_open(chapter: int) -> bool:
	return _is_unlocked((chapter - 1) * ChapterCatalog.SUBCHAPTERS + 1)

## El color de luz del capítulo, aclarado para que se lea como texto.
func _color(chapter: int) -> Color:
	return ChapterCatalog.glow(chapter).lerp(Color.WHITE, 0.2)

# --- Armado -----------------------------------------------------------------

func _build_world() -> void:
	_world = Control.new()
	# Con tamaño real: sin él, Godot no la dibuja cuando su origen sale de _area.
	_world.size = BOUNDS.end
	if heroic:
		_world.modulate = HEROIC_TINT
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_world)
	_layer(_draw_sky)
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		var texture: Texture2D = load(ART + "isla%d.png" % chapter)
		_layer(func(on: CanvasItem): on.draw_texture_rect(texture, Rect2(ISLES[chapter - 1], ISLE_SIZE), false), not _is_open(chapter))
	_layer(_draw_road)
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		var boss := _layer(_draw_boss.bind(chapter, load(ART + "jefe%d.png" % chapter)), not _is_open(chapter))
		boss.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for index in range(1, ChapterCatalog.STAGE_COUNT + 1):
		var landmark: Texture2D = load(ART + "etapa_%d_%d.png" % [ChapterCatalog.chapter_of_stage(index), ChapterCatalog.subchapter_of_stage(index)])
		_layer(_draw_stop.bind(index, landmark), stage_state(index) == "Bloqueada")
	# Carteles aparte, sin escalar: el texto queda nítido y siempre igual.
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.add_child(_labels)
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		var plaque := _tag("%d. %s · %d/%d" % [chapter, UiTheme.title_text(str(ChapterCatalog.info(chapter)["name"])), _cleared_in(chapter), ChapterCatalog.SUBCHAPTERS], _color(chapter), 17)
		plaque.name = "Plaque%d" % chapter
		plaque.add_theme_color_override("font_color", _color(chapter))
		plaque.pressed.connect(_open_chapter.bind(chapter))
		_plaques.append(plaque)
	for index in range(1, ChapterCatalog.STAGE_COUNT + 1):
		var state := stage_state(index)
		var tag := _tag(ChapterCatalog.stage_code(index), UiTheme.BORDER if state == "Bloqueada" else STATE_COLORS[state], 16)
		tag.name = "Stage%d" % index
		tag.icon = UiTheme.icon(STATE_ICONS[state])
		tag.add_theme_constant_override("icon_max_width", 18)
		tag.pressed.connect(_on_stage_pressed.bind(index))
		_tags.append(tag)
	_here = _label("Estás aquí", 15, Color("07222a"))
	var style := StyleBoxFlat.new()
	style.bg_color = UiTheme.ACCENT
	style.set_corner_radius_all(6)
	style.content_margin_left = 9; style.content_margin_right = 9
	style.content_margin_top = 1; style.content_margin_bottom = 2
	_here.add_theme_stylebox_override("normal", style)
	_here.add_theme_constant_override("outline_size", 0)
	_here.add_theme_constant_override("shadow_outline_size", 0)
	_here.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_labels.add_child(_here)

## Capa del mundo que dibuja `painter` (recibe el nodo). Las texturas las guarda
## quien llama: cargadas dentro del dibujo se liberan al terminar. Va apagada si es algo
## que todavía no se abrió.
func _layer(painter: Callable, locked := false) -> Control:
	var layer := Control.new()
	layer.size = BOUNDS.end
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if locked:
		layer.material = _locked_material()
	layer.draw.connect(func(): painter.call(layer))
	_world.add_child(layer)
	return layer

var _locked: ShaderMaterial

func _locked_material() -> ShaderMaterial:
	if _locked == null:
		_locked = ShaderMaterial.new()
		_locked.shader = Shader.new()
		_locked.shader.code = LOCKED_SHADER
	return _locked

func _tag(text_value: String, border: Color, font_size: int) -> Button:
	var tag := Button.new()
	tag.text = text_value
	# El toque lo resuelve _on_map_input, para poder arrastrar desde cualquier
	# lado; el foco del teclado sí entra por aquí.
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", font_size)
	tag.set_meta("border", border)
	_style_tag(tag, false)
	_labels.add_child(tag)
	return tag

func _style_tag(tag: Button, selected: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = UiTheme.TEXT if selected else Color(UiTheme.BG_DEEP, 0.95)
	style.border_color = Color.WHITE if selected else tag.get_meta("border")
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left = 8; style.content_margin_right = 9
	style.content_margin_top = 3; style.content_margin_bottom = 4
	for state in ["normal", "hover", "pressed"]:
		tag.add_theme_stylebox_override(state, style)

## Oscurece el borde de arriba: el HUD y los accesos se leen aunque pase una
## isla o un cartel por debajo.
func _build_veil() -> void:
	var fade := GradientTexture2D.new()
	fade.width = 4; fade.height = 64
	fade.fill_to = Vector2(0, 1)
	fade.gradient = Gradient.new()
	var sky := HEROIC_SKY if heroic else SKY
	fade.gradient.set_color(0, Color(sky, 0.97))
	fade.gradient.set_color(1, Color(sky, 0.0))
	fade.gradient.add_point(0.7, Color(sky, 0.88))
	var veil := TextureRect.new()
	veil.texture = fade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_TOP_WIDE)
	veil.offset_bottom = top_inset + 24.0
	_area.add_child(veil)

func _build_zoom_buttons() -> void:
	var box := VBoxContainer.new()
	_zoom_box = box
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -56; box.offset_right = -10
	box.offset_bottom = -SHEET_GAP - bottom_inset; box.offset_top = box.offset_bottom
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.add_theme_constant_override("separation", 8)
	_area.add_child(box)
	box.add_child(_round_button("ZoomIn", func(): _zoom_by(1.35), func(on: Control):
		on.draw_rect(Rect2(14, 21, 18, 4), UiTheme.TEXT)
		on.draw_rect(Rect2(21, 14, 4, 18), UiTheme.TEXT)))
	box.add_child(_round_button("ZoomOut", func(): _zoom_by(1.0 / 1.35), func(on: Control):
		on.draw_rect(Rect2(14, 21, 18, 4), UiTheme.TEXT)))
	box.add_child(_round_button("ShowAll", _show_world, func(on: Control):
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var at := Vector2(23, 23) + corner * 9.0
			on.draw_polyline(PackedVector2Array([at - Vector2(corner.x * 7, 0), at, at - Vector2(0, corner.y * 7)]), UiTheme.TEXT, 2.5)))
	var mine := _round_button("ShowMine", _show_mine, Callable())
	mine.add_child(_picture(UiTheme.icon("target.png"), Rect2(10, 10, 26, 26)))
	box.add_child(mine)

func _round_button(node_name: String, action: Callable, painter: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(46, 46)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.1, 0.9)
	style.border_color = Color(UiTheme.GOLD, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(23)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(action)
	if painter.is_valid():
		button.draw.connect(func(): painter.call(button))
	UiTheme.install_press_feedback(button)
	return button

func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	_sheet.name = "Sheet"
	_sheet.visible = false
	_sheet.anchor_left = 0.5; _sheet.anchor_right = 0.5; _sheet.anchor_top = 1.0; _sheet.anchor_bottom = 1.0
	_sheet.offset_left = -183; _sheet.offset_right = 183
	_sheet.offset_bottom = -SHEET_GAP - bottom_inset
	_sheet.offset_top = _sheet.offset_bottom
	_sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sheet_style = UiTheme.panel(UiTheme.BORDER, 12, 2)
	_sheet_style.set_content_margin_all(12)
	_sheet.add_theme_stylebox_override("panel", _sheet_style)
	_area.add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_sheet.add_child(box)
	if GameState.is_heroic_open():
		var campaigns := HBoxContainer.new()
		campaigns.add_theme_constant_override("separation", 8)
		box.add_child(campaigns)
		campaigns.add_child(_campaign_tab(false))
		campaigns.add_child(_campaign_tab(true))
	var row := HBoxContainer.new()
	box.add_child(row)
	_previous = _round_button("Previous", func(): _step(-1), _draw_arrow.bind(-1.0))
	_next = _round_button("Next", func(): _step(1), _draw_arrow.bind(1.0))
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for arrow in [_previous, _next]:
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_previous); row.add_child(info); row.add_child(_next)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 8)
	info.add_child(top)
	_sheet_code = _label("", 16, UiTheme.TEXT)
	_sheet_state = _label("", 16, UiTheme.TEXT)
	top.add_child(_sheet_code); top.add_child(_sheet_state)
	_sheet_name = _label("", 22, UiTheme.TEXT)
	UiTheme.style_title(_sheet_name, 22)
	info.add_child(_sheet_name)
	_sheet_boss = _label("", 15, UiTheme.TEXT_MUTED)
	info.add_child(_sheet_boss)
	if heroic:
		_sheet_rules = _label("", 15, HeroicCatalog.COLOR.lerp(Color.WHITE, 0.25))
		box.add_child(_sheet_rules)
		_sheet_prize = _label("", 15, UiTheme.GOLD)
		box.add_child(_sheet_prize)
	_play = Button.new()
	_play.name = "Play"
	_play.custom_minimum_size = Vector2(0, 52)
	_play.add_theme_font_size_override("font_size", 20)
	UiTheme.apply_primary_flat(_play)
	_play.add_theme_stylebox_override("disabled", UiTheme.slot(false, 6))
	_play.pressed.connect(_play_selected)
	box.add_child(_play)
	_cost = HBoxContainer.new()
	_cost.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_cost.offset_left = -72; _cost.offset_right = -16
	_cost.alignment = BoxContainer.ALIGNMENT_END
	_cost.add_theme_constant_override("separation", 2)
	_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(_cost)
	var flask := UiTheme.icon_rect("energia.png", 26.0)
	flask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost.add_child(flask)
	var amount := _label(str(GameState.ENERGY_COST), 19, UiTheme.PRIMARY_TEXT)
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cost.add_child(amount)

## Normal o Heroica, para la etapa de la ficha.
func _campaign_tab(is_heroic: bool) -> Button:
	var tab := Button.new()
	tab.name = "HeroicTab" if is_heroic else "NormalTab"
	tab.text = "Heroica" if is_heroic else "Normal"
	tab.custom_minimum_size = Vector2(0, 44)
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.add_theme_font_size_override("font_size", 17)
	var color := HeroicCatalog.COLOR if is_heroic else UiTheme.ACCENT
	var active := is_heroic == heroic
	var style := StyleBoxFlat.new()
	style.bg_color = UiTheme.BG_DEEP.lerp(color, 0.28 if active else 0.0)
	style.border_color = color if active else UiTheme.BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	for state in ["normal", "hover", "pressed"]:
		tab.add_theme_stylebox_override(state, style)
	for key in ["font_color", "font_hover_color", "font_pressed_color"]:
		tab.add_theme_color_override(key, UiTheme.TEXT if active else UiTheme.TEXT_MUTED)
	tab.pressed.connect(_pick_campaign.bind(is_heroic))
	UiTheme.install_press_feedback(tab)
	return tab

## La misma etapa en la otra campaña: ni la ficha ni la vista se mueven.
func _pick_campaign(value: bool) -> void:
	if value == heroic:
		return
	var stage := _selected
	var origin := _origin
	var zoom := _zoom
	show_campaign(value)
	_apply_view(origin, zoom)
	_on_stage_pressed(stage)

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = rect.position
	picture.size = rect.size
	return picture

# --- Dibujo del mundo -------------------------------------------------------

func _draw_sky(on: CanvasItem) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var colors: Array[Color] = [Color("2b2a4d"), Color("3d3c69"), Color("6f6ba8"), Color("c9c6f0")]
	for i in 700:
		var at := Vector2(random.randi_range(-150, 400), random.randi_range(-130, 560)) * 4.0
		on.draw_rect(Rect2(at, Vector2(4, 4)), colors[int(pow(random.randf(), 2.0) * 3.99)])
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	on.set_meta("glow", glow) # que viva tanto como el dibujo
	for chapter in range(1, ChapterCatalog.CHAPTER_COUNT + 1):
		on.draw_texture_rect(glow, Rect2(ISLES[chapter - 1], ISLE_SIZE).grow(90), false, Color(HeroicCatalog.COLOR if heroic else ChapterCatalog.glow(chapter), 0.34 if _is_open(chapter) else 0.08))

func _draw_boss(on: CanvasItem, chapter: int, texture: Texture2D) -> void:
	var feet := ISLES[chapter - 1] + (BOSS_LEFT if chapter % 2 == 1 else BOSS_RIGHT)
	var box := Vector2(BOSS_HEIGHT * texture.get_width() / texture.get_height(), BOSS_HEIGHT)
	_draw_shadow(on, feet, box.x * 0.4)
	on.draw_texture_rect(texture, Rect2(feet - Vector2(box.x / 2.0, box.y), box), false)

func _draw_stop(on: CanvasItem, index: int, texture: Texture2D) -> void:
	var feet := stage_position(index) + Vector2(0, 14)
	var box := texture.get_size() * 1.7
	if index == _current_stage() and not _is_cleared(index):
		for step in 3:
			_draw_ellipse(on, feet, box.x * (0.62 + 0.14 * step), Color(UiTheme.ACCENT, 0.3))
	_draw_shadow(on, feet, box.x * 0.5)
	on.draw_texture_rect(texture, Rect2(feet - Vector2(box.x / 2.0, box.y), box), false)

func _draw_shadow(on: CanvasItem, feet: Vector2, radius: float) -> void:
	_draw_ellipse(on, feet, radius, Color(0.02, 0.02, 0.06, 0.5))

func _draw_ellipse(on: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(center + Vector2.from_angle(TAU * i / 24.0) * Vector2(radius, radius * 0.32))
	on.draw_colored_polygon(points, color)

## Puntos de etapa a etapa (del color de la que abren) y un puente de tablas
## entre isla e isla.
func _draw_road(on: CanvasItem) -> void:
	for index in range(1, ChapterCatalog.STAGE_COUNT):
		var from := stage_position(index)
		var to := stage_position(index + 1)
		var bridge := ChapterCatalog.chapter_of_stage(index) != ChapterCatalog.chapter_of_stage(index + 1)
		var middle := (from + to) / 2.0 + (Vector2(0, -46) if bridge else Vector2(-24.0 if from.x < to.x else 24.0, 0))
		var curve := Curve2D.new()
		for i in 25:
			var t := i / 24.0
			curve.add_point(from.lerp(middle, t).lerp(middle.lerp(to, t), t))
		var length := curve.get_baked_length()
		var state := stage_state(index + 1)
		if bridge:
			on.draw_polyline(curve.get_baked_points(), Color("07080f"), 30.0)
			var plank := Color("35304a") if state == "Bloqueada" else Color("7d5f45")
			var at := 5.0
			while at < length:
				var center := curve.sample_baked(at)
				var ahead := (curve.sample_baked(minf(at + 2.0, length)) - curve.sample_baked(maxf(at - 2.0, 0.0))).normalized()
				on.draw_line(center - ahead.orthogonal() * 12.0, center + ahead.orthogonal() * 12.0, plank, 9.0)
				at += 13.0
		var dot := 0.0
		while dot <= length:
			on.draw_circle(curve.sample_baked(dot), 6.0, Color("07080f"))
			on.draw_circle(curve.sample_baked(dot), 3.6, ROAD_COLORS[state])
			dot += 17.0

func _draw_arrow(on: Control, side: float) -> void:
	var tint: Color = Color(UiTheme.TEXT, 0.3) if (on as Button).disabled else UiTheme.TEXT
	on.draw_polyline(PackedVector2Array([Vector2(23 - side * 4, 14), Vector2(23 + side * 5, 23), Vector2(23 - side * 4, 32)]), tint, 3.0)

# --- Elegir -----------------------------------------------------------------

func _on_stage_pressed(index: int) -> void:
	var was_far := _zoom < FAR_ZOOM
	_sheet_open = true
	_select(index)
	if was_far:
		_show_chapter_of_selected()
		return
	_apply_view(_origin, _zoom)
	# Que la ficha recién abierta no tape la etapa.
	var spot := _origin + (stage_position(index) - Vector2(0, 25)) * _zoom
	if not _view(_zoom).grow(-50).has_point(spot):
		_look_at(stage_position(index) - Vector2(0, 25), _zoom)

## True si había una ficha abierta.
func close_sheet() -> bool:
	if not _sheet_open:
		return false
	_sheet_open = false
	_select(_selected)
	_apply_view(_origin, _zoom)
	return true

func _step(by: int) -> void:
	_select(clampi(_selected + by, 1, ChapterCatalog.STAGE_COUNT))
	_show_chapter_of_selected()

## Cartel o isla: va al capítulo; la etapa que toca ahí queda como referencia.
func _open_chapter(chapter: int) -> void:
	close_sheet()
	var first := (chapter - 1) * ChapterCatalog.SUBCHAPTERS + 1
	_select(clampi(_current_stage(), first, first + ChapterCatalog.SUBCHAPTERS - 1))
	_show_chapter(chapter)

func _select(index: int) -> void:
	_selected = index
	var chapter := ChapterCatalog.chapter_of_stage(index)
	var state := stage_state(index)
	for i in _tags.size():
		var shown := _sheet_open and i + 1 == index
		_style_tag(_tags[i], shown)
		_tags[i].add_theme_color_override("font_color", UiTheme.BG_DEEP if shown else (UiTheme.TEXT_MUTED if stage_state(i + 1) == "Bloqueada" else UiTheme.TEXT))
	_sheet_style.border_color = _color(chapter)
	_sheet_code.text = ChapterCatalog.stage_code(index)
	_sheet_state.text = state
	_sheet_state.add_theme_color_override("font_color", STATE_COLORS[state])
	_sheet_name.text = UiTheme.title_text(ChapterCatalog.stage_name(index))
	var variant := int(EmberfallBoss.Variant[ChapterCatalog.boss_variant_name(chapter)])
	_sheet_boss.text = "Jefe: %s" % EmberfallBoss.VARIANT_INFO[variant]["name"]
	_play.disabled = state == "Bloqueada"
	_play.text = _locked_text(index) if _play.disabled else "JUGAR"
	_play.add_theme_font_size_override("font_size", 16 if _play.disabled else 20)
	_cost.visible = not _play.disabled
	if heroic:
		_sheet_rules.text = HeroicCatalog.rules_text(index)
		if state == "Superada":
			_sheet_prize.text = "Al repetir: +50%% de oro y %d de Esencia" % HeroicCatalog.REPEAT_ESSENCE
		else:
			_sheet_prize.text = "Premio: %d oro · %d gemas · %d Esencia" % [HeroicCatalog.FIRST_GOLD, HeroicCatalog.FIRST_GEMS, HeroicCatalog.FIRST_ESSENCE]
			if ChapterCatalog.subchapter_of_stage(index) == ChapterCatalog.SUBCHAPTERS:
				_sheet_prize.text += "\ny un objeto épico o mejor"
	_previous.disabled = index == 1
	_next.disabled = index == ChapterCatalog.STAGE_COUNT
	_previous.queue_redraw(); _next.queue_redraw()

func _locked_text(index: int) -> String:
	return HeroicCatalog.locked_text(index) if heroic else ChapterCatalog.locked_text(index)

func _play_selected() -> void:
	if _is_unlocked(_selected):
		play_requested.emit(_selected, heroic)

# --- Moverse por el mapa ----------------------------------------------------

## Parte del mapa que queda a la vista: sin lo que tapan los bordes ni la ficha
## cuando está abierta (de lejos se esconde).
func _view(zoom: float) -> Rect2:
	var bottom := bottom_inset
	if _sheet_open and zoom >= FAR_ZOOM:
		bottom += _sheet.get_combined_minimum_size().y + SHEET_GAP
	var top_left := Vector2(0.0, top_inset) + (far_inset if zoom < FAR_ZOOM else Vector2.ZERO)
	return Rect2(top_left, (_area.size - top_left - Vector2(0.0, bottom)).max(Vector2.ONE))

func _min_zoom() -> float:
	var room := _view(0.0).size
	return minf(room.x / BOUNDS.size.x, room.y / BOUNDS.size.y)

## Acerca el mapa a un punto del mundo.
func _look_at(point: Vector2, zoom: float, animate := true) -> void:
	zoom = clampf(zoom, _min_zoom(), MAX_ZOOM)
	_move_to(_view(zoom).get_center() - point * zoom, zoom, animate)

func _show_chapter(chapter: int, animate := true) -> void:
	var zoom := clampf(_area.size.x / 560.0, 0.68, 1.05)
	var point := ISLES[chapter - 1] + ISLE_SIZE / 2.0
	# Si la isla no entra de alto, manda la etapa elegida.
	if _view(zoom).size.y < ISLE_SIZE.y * zoom:
		point.y = stage_position(_selected).y - 25.0
	_look_at(point, zoom, animate)

func _show_mine() -> void:
	close_sheet()
	_select(_current_stage())
	_show_chapter_of_selected()

func _show_world() -> void:
	_look_at(BOUNDS.get_center(), 0.0)

func _zoom_by(factor: float, pivot := Vector2.INF, animate := true) -> void:
	if pivot == Vector2.INF:
		pivot = _view(_zoom).get_center()
	var zoom := clampf(_zoom * factor, _min_zoom(), MAX_ZOOM)
	_move_to(pivot - (pivot - _origin) * zoom / _zoom, zoom, animate)

func _move_to(origin: Vector2, zoom: float, animate := false) -> void:
	if _tween != null:
		_tween.kill()
	if _area.size.x < 2.0:
		return
	origin = _clamped(origin, zoom)
	if not animate or GameState.reduce_motion or not is_inside_tree():
		_apply_view(origin, zoom)
		return
	var from := _origin
	var from_zoom := _zoom
	_tween = create_tween()
	_tween.tween_method(func(t: float): _apply_view(from.lerp(origin, t), lerpf(from_zoom, zoom, t)), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## No deja que el mundo se pierda de vista; si entra entero, queda centrado.
func _clamped(origin: Vector2, zoom: float) -> Vector2:
	var view := _view(zoom)
	var margin := Vector2(120, 60) if zoom >= FAR_ZOOM else Vector2.ZERO
	var start := (BOUNDS.position - margin) * zoom
	var finish := (BOUNDS.end + margin) * zoom
	for axis in 2:
		if finish[axis] - start[axis] <= view.size[axis]:
			origin[axis] = view.get_center()[axis] - (start[axis] + finish[axis]) / 2.0
		else:
			origin[axis] = clampf(origin[axis], view.end[axis] - finish[axis], view.position[axis] - start[axis])
	return origin

func _apply_view(origin: Vector2, zoom: float) -> void:
	_origin = origin
	_zoom = zoom
	_world.position = origin
	_world.scale = Vector2(zoom, zoom)
	var far := zoom < FAR_ZOOM
	_sheet.visible = _sheet_open and not far
	_zoom_box.visible = not _sheet.visible
	for i in _tags.size():
		_tags[i].visible = not far
		_place(_tags[i], stage_position(i + 1) + Vector2(0, 20))
	for i in _plaques.size():
		_plaques[i].add_theme_font_size_override("font_size", 14 if far else 17)
		_place(_plaques[i], ISLES[i] + PLAQUE)
	var current := _current_stage()
	_here.visible = not far and not _is_cleared(current)
	_place(_here, stage_position(current) - Vector2(0, 108), 1.0)

## Cartel centrado bajo un punto del mundo (o encima, con `above` en 1).
func _place(label: Control, point: Vector2, above := 0.0) -> void:
	label.size = label.get_combined_minimum_size()
	label.position = (_origin + point * _zoom - Vector2(label.size.x / 2.0, label.size.y * above)).round()

## Con dos dedos Godot manda cada toque y, además, el primero como mouse: los
## toques se siguen por dedo y ese mouse repetido se ignora.
func _on_map_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMagnifyGesture:
		_zoom_by(event.factor, event.position, false)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(0, event.position)
			else:
				_release(0, event.position, false)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_by(1.15, event.position, false)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_by(1.0 / 1.15, event.position, false)
	elif event is InputEventMouseMotion and _touches.has(0):
		_drag(0, event.position)

func _press(finger: int, at: Vector2) -> void:
	_touches[finger] = at
	# Un segundo dedo nunca termina en un toque.
	_travel = 0.0 if _touches.size() == 1 else INF

func _drag(finger: int, at: Vector2) -> void:
	if not _touches.has(finger):
		return
	var before: Vector2 = _touches[finger]
	if _touches.size() == 1:
		_travel += before.distance_to(at)
		_touches[finger] = at
		if _travel > TAP_SLOP:
			_move_to(_origin + at - before, _zoom)
		return
	var other: Vector2 = _touches[_touches.keys().filter(func(key: int): return key != finger)[0]]
	_touches[finger] = at
	var gap := before.distance_to(other)
	if gap > 1.0:
		_zoom_by(at.distance_to(other) / gap, (at + other) / 2.0, false)
	_move_to(_origin + (at - before) / 2.0, _zoom)

func _release(finger: int, at: Vector2, canceled: bool) -> void:
	if not _touches.erase(finger):
		return
	if _touches.is_empty() and not canceled and _travel <= TAP_SLOP:
		_tap(at)

func _tap(at: Vector2) -> void:
	for button: Button in _tags + _plaques:
		if button.visible and button.get_rect().grow(6).has_point(at):
			button.pressed.emit()
			return
	var point := (at - _origin) / _zoom
	if _zoom >= FAR_ZOOM:
		for index in range(1, ChapterCatalog.STAGE_COUNT + 1):
			if Rect2(stage_position(index) - Vector2(52, 92), Vector2(104, 112)).has_point(point):
				_tags[index - 1].pressed.emit()
				return
		close_sheet()
		return
	for i in ISLES.size():
		if Rect2(ISLES[i], ISLE_SIZE).grow(-20).has_point(point):
			_plaques[i].pressed.emit()
			return
