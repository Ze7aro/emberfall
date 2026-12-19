extends CanvasGroup
class_name EmberfallAreaLayer

## Paints the ground tint of every ability area (pools, storms, the fire
## aura, meteor markers, blasts) as one flat layer. Inside the layer each area
## is opaque, and only the finished layer is blended over the floor, so areas
## that overlap never add up: every pixel shows a single area's color.
##
## An area joins the GROUP, has a `radius` and draws its shape in
## paint_area(canvas), where alpha is only how far it has faded in or out.

const GROUP := &"ability_area"
const STRENGTH := 0.3

const SHADER := "shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D layer : hint_screen_texture, repeat_disable, filter_nearest;
void fragment() {
	vec4 c = textureLod(layer, SCREEN_UV, 0.0);
	if (c.a > 0.0001) { c.rgb /= c.a; }
	COLOR *= c;
}"

var _painter: Node2D
var _areas: Array[Node] = []

func _init() -> void:
	z_index = -1 # On the ground, under enemies and the player.
	self_modulate.a = STRENGTH
	var shader := Shader.new()
	shader.code = SHADER
	var group_material := ShaderMaterial.new()
	group_material.shader = shader
	material = group_material
	_painter = EmberfallVfxArt.sprite_layer(self, _paint)
	visible = false

func _process(_delta: float) -> void:
	_areas = get_tree().get_nodes_in_group(GROUP)
	# Hidden while empty: the layer costs a copy of the screen.
	visible = not _areas.is_empty()
	if not visible:
		return
	# Biggest first, so a small area is never lost under a big one.
	_areas.sort_custom(func(a, b):
		return a.radius > b.radius if a.radius != b.radius else a.get_instance_id() < b.get_instance_id())
	_painter.queue_redraw()

func _paint(canvas: CanvasItem) -> void:
	var to_layer := get_global_transform().affine_inverse()
	var bounds := Rect2()
	for area in _areas:
		if is_instance_valid(area):
			var place := to_layer * (area as Node2D).get_global_transform()
			var reach := Vector2.ONE * float(area.radius) * 1.2
			var covered := place * Rect2(-reach, reach * 2.0)
			bounds = bounds.merge(covered) if bounds.has_area() else covered
			canvas.draw_set_transform_matrix(place)
			area.paint_area(canvas)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	EmberfallShape.set_bounds(canvas, bounds)
