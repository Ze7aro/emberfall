extends Node2D
class_name EmberfallPersistentAura

## Visual-only companion for Aura Ígnea: a child of the player, at the
## feet, that just follows them. Damage and intervals stay owned by
## game_world. The ring of fire is the aura_ignea shader (assets/habilidades/
## efectos/aura/emberfall_aura_ignea): flames and embers on the edge, the
## centre left clear. The ground under it gets the shared area tint, and
## Corona Solar adds gold rays turning around the edge.

const ART_DIR := "res://assets/habilidades/efectos/aura/emberfall_aura_ignea/aura/"
const SHADER := preload(ART_DIR + "aura_ignea.gdshader")
const QUAD := preload(ART_DIR + "aura_ignea_static.png")
## The ring's base sits at 35.2% of the 256 px quad; flames rise past it.
const RING_SHARE := 256.0 * 0.352
const CYCLE_SECONDS := 1.2
## Absolute z, like the ground effects: under enemies and the hero.
const RING_Z := -1

var radius := 44.0
var evolved := false
var ring: Sprite2D
var ring_material: ShaderMaterial
var _time := 0.0
var _phase := 0.0
var _color := Color("ff8a3d")

func _init() -> void:
	material = EmberfallFx.additive()

func _ready() -> void:
	add_to_group(EmberfallAreaLayer.GROUP)
	ring_material = ShaderMaterial.new()
	ring_material.shader = SHADER
	# Round like the damage area (the art's default squashes it to 0.9).
	ring_material.set_shader_parameter("vertical_ratio", 1.0)
	ring_material.set_shader_parameter("effect_opacity", 1.0)
	ring = Sprite2D.new()
	ring.texture = QUAD
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring.material = ring_material
	ring.z_as_relative = false
	ring.z_index = RING_Z
	add_child(ring)
	_fit_ring()

## Re-run on every pick so Área / level / Corona Solar resize the visual.
func setup(aura_radius: float, is_evolved: bool) -> void:
	radius = aura_radius
	evolved = is_evolved
	_color = AbilityCatalog.color("fire")
	if evolved:
		_color = EmberfallFx.evolved_color(_color)
	_fit_ring()

func _fit_ring() -> void:
	if ring:
		ring.scale = Vector2.ONE * radius / RING_SHARE

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_time += delta
	_phase = fposmod(_phase + delta / CYCLE_SECONDS, 1.0)
	ring_material.set_shader_parameter("phase", _phase)
	if evolved:
		queue_redraw()

## Corona Solar: short sun rays turning slowly around the edge.
func _draw() -> void:
	if not evolved:
		return
	var flicker := 0.85 + 0.15 * sin(_time * 9.0) * sin(_time * 5.3)
	for i in 12:
		var dir := Vector2.from_angle(_time * 0.5 + TAU * float(i) / 12.0)
		var reach := 1.1 + 0.05 * sin(_time * 4.0 + i)
		draw_line(dir * radius * 0.94, dir * radius * (reach + 0.06), Color(EmberfallFx.GOLD, 0.6 * flicker), 3.0)

## Ground tint, blended once with every other area (EmberfallAreaLayer).
func paint_area(canvas: CanvasItem) -> void:
	EmberfallShape.disc(canvas, Vector2.ZERO, radius, _color)
