extends TextureRect
class_name EmberfallWorldView

## Shows a run drawn at fewer pixels than the screen has (Configuración >
## Calidad gráfica) and stretched to fill it. The HUD is not in here, so texts
## and buttons stay sharp. In Alta it isn't used: the world draws directly.

## Share of the screen's pixels per side: Baja, Media, Alta.
const SCALES := [0.5, 0.75, 1.0]
## Never narrower than this, or a 720-wide phone would turn into a blur.
const MIN_WIDTH := 480

var viewport: SubViewport
var _scale := 1.0

static func needed(quality: int) -> bool:
	return quality < SCALES.size() - 1

## Pixels to draw for a window of `window` pixels.
static func render_size(window: Vector2i, scale_factor: float) -> Vector2i:
	if window.x <= 0 or window.y <= 0:
		return Vector2i(2, 2)
	var width := mini(window.x, maxi(MIN_WIDTH, int(round(window.x * scale_factor))))
	return Vector2i(width, maxi(2, int(round(float(window.y) * width / window.x))))

func setup(quality: int) -> void:
	_scale = float(SCALES[clampi(quality, 0, SCALES.size() - 1)])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	viewport = SubViewport.new()
	viewport.size_2d_override_stretch = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# A new viewport smooths textures; the game's art is drawn unsmoothed.
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	texture = viewport.get_texture()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var logical := get_viewport_rect().size
	viewport.size = render_size(Vector2i(get_viewport().get("size")), _scale)
	viewport.size_2d_override = Vector2i(logical.round())
