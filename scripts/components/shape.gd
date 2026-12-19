class_name EmberfallShape
extends RefCounted

## Cheap shapes for anything drawn many times per frame in combat. Godot's
## draw_circle(), draw_arc(), draw_polyline() and draw_colored_polygon() build
## and upload a new mesh on every call, which was the slowest thing on screen
## with an evolved build. These draw from one small shared texture (so they
## batch together) or reuse meshes built once. Names no autoload, so any
## component can use it.

const ATLAS_SIZE := Vector2i(512, 256)
const SOFT_REGION := Rect2(0, 0, 256, 256)
## 4 px inside its 128 px cell, so mipmaps don't bleed into the neighbours.
const DISC_REGION := Rect2(260, 4, 120, 120)
const RING_REGION := Rect2(388, 4, 120, 120)
const RING_SHARE := 0.15
const WHITE_REGION := Rect2(272, 144, 32, 32)
## Status badges, copied in so the icons of a whole swarm go out together.
const BADGES := {
	"burn": Rect2(324, 132, 56, 56), "poison": Rect2(388, 132, 56, 56), "freeze": Rect2(452, 132, 56, 56),
}
const BADGE_PATH := "res://assets/habilidades/efectos/estados/%s.png"
static var _badges_ready := {} # status -> true once its art is in the atlas
## Past this radius the disc texture would look blocky under nearest
## filtering: bigger circles use a shared mesh instead.
const MAX_TEXTURE_RADIUS := 64.0
const CIRCLE_POINTS := 64

static var _atlas: ImageTexture
static var _circle: ArrayMesh
static var _bands := {} # Vector3(span, width / radius, flatten) -> ArrayMesh

## Soft halo, solid disc, ring and a white block, all in one texture.
static func atlas() -> Texture2D:
	if _atlas == null:
		var image := Image.create_empty(ATLAS_SIZE.x, ATLAS_SIZE.y, false, Image.FORMAT_RGBA8)
		# White everywhere, so filtering never darkens an edge.
		image.fill(Color(1, 1, 1, 0))
		image.blit_rect(_soft_image(), Rect2i(0, 0, 256, 256), Vector2i.ZERO)
		var middle := DISC_REGION.get_center() - Vector2(0.5, 0.5)
		var radius := DISC_REGION.size.x * 0.5
		for y in range(4, 124):
			for x in range(260, 380):
				var inside := radius - Vector2(x, y).distance_to(middle)
				image.set_pixel(x, y, Color(1, 1, 1, clampf(inside, 0.0, 1.0)))
				var band := minf(inside, radius * RING_SHARE - inside)
				image.set_pixel(x + 128, y, Color(1, 1, 1, clampf(band, 0.0, 1.0)))
		image.fill_rect(Rect2i(256, 128, 64, 64), Color.WHITE)
		for status: String in BADGES:
			var art := _image(BADGE_PATH % status)
			if art:
				var cell := Rect2i(BADGES[status])
				art.resize(cell.size.x, cell.size.y, Image.INTERPOLATE_LANCZOS)
				# Dark surroundings: the badges have a dark edge of their own.
				image.fill_rect(cell.grow(4), Color(0, 0, 0, 0))
				image.blit_rect(art, Rect2i(Vector2i.ZERO, cell.size), cell.position)
				_badges_ready[status] = true
		image.generate_mipmaps()
		_atlas = ImageTexture.create_from_image(image)
	return _atlas

## An image in the atlas format, or null when there is no art for it.
static func _image(path: String) -> Image:
	if not ResourceLoader.exists(path):
		return null
	var image := (load(path) as Texture2D).get_image()
	if image == null or image.is_empty() or (image.is_compressed() and image.decompress() != OK):
		return null
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	return image

## Status badge centred on `at`. False when it has no art: draw a glyph then.
static func badge(canvas: CanvasItem, status: String, at: Vector2, size: float) -> bool:
	var texture := atlas()
	if not _badges_ready.has(status):
		return false
	canvas.draw_texture_rect_region(texture, Rect2(at - Vector2.ONE * size * 0.5, Vector2.ONE * size), BADGES[status])
	return true

## Radial falloff: opaque centre to nothing at the edge.
static func _soft_image() -> Image:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
	var soft := GradientTexture2D.new()
	soft.gradient = gradient
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 256
	soft.height = 256
	var image := soft.get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

## Halo that reaches exactly `reach` from the centre.
static func soft(canvas: CanvasItem, at: Vector2, reach: float, color: Color) -> void:
	var half := Vector2(reach, reach)
	canvas.draw_texture_rect_region(atlas(), Rect2(at - half, half * 2.0), SOFT_REGION, color)

## Tells the engine how far a canvas item draws from its origin. Godot ignores
## the scale given to draw_mesh() when it works out what is on screen, so
## anything made of big discs and arcs would vanish (or be cut) as soon as its
## centre left the view.
static func set_reach(canvas: CanvasItem, reach: float) -> void:
	set_bounds(canvas, Rect2(-reach, -reach, reach * 2.0, reach * 2.0))

static func set_bounds(canvas: CanvasItem, area: Rect2) -> void:
	RenderingServer.canvas_item_set_custom_rect(canvas.get_canvas_item(), true, area)

## Filled circle.
static func disc(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0:
		return
	if radius > MAX_TEXTURE_RADIUS:
		canvas.draw_mesh(_circle_mesh(), null, Transform2D(0.0, Vector2(radius, radius), 0.0, at), color)
		return
	var half := Vector2(radius, radius)
	canvas.draw_texture_rect_region(atlas(), Rect2(at - half, half * 2.0), DISC_REGION, color)

## Filled ellipse, for flat shadows.
static func oval(canvas: CanvasItem, at: Vector2, radii: Vector2, color: Color) -> void:
	canvas.draw_texture_rect_region(atlas(), Rect2(at - radii, radii * 2.0), DISC_REGION, color)

## Straight line drawn from the shared texture, so it batches with discs and
## halos. Leaves the canvas item's draw transform at identity.
static func ray(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	canvas.draw_set_transform_matrix(Transform2D(to - from, (to - from).orthogonal().normalized() * width, from))
	canvas.draw_texture_rect_region(atlas(), Rect2(0, -0.5, 1, 1), WHITE_REGION, color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

## Thin ring from the shared texture: its width is always RING_SHARE of the
## radius. Cheaper than arc() for effects that appear by the dozen.
static func halo_ring(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var half := Vector2(radius, radius)
	canvas.draw_texture_rect_region(atlas(), Rect2(at - half, half * 2.0), RING_REGION, color)

## Filled rectangle that batches with the discs and halos around it.
static func rect(canvas: CanvasItem, area: Rect2, color: Color) -> void:
	canvas.draw_texture_rect_region(atlas(), area, WHITE_REGION, color)

## Filled rhombus with corners at ±`a` and ±`b` from `at`. Leaves the canvas
## item's draw transform at identity.
static func rhombus(canvas: CanvasItem, at: Vector2, a: Vector2, b: Vector2, color: Color) -> void:
	canvas.draw_set_transform_matrix(Transform2D(a + b, a - b, at - a))
	canvas.draw_texture_rect_region(atlas(), Rect2(0, 0, 1, 1), WHITE_REGION, color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

## Arc outline from angle `start`, `span` radians long (TAU = full ring).
## `flatten` < 1 squashes a full ring into a ground ellipse, keeping the width.
static func arc(canvas: CanvasItem, at: Vector2, radius: float, start: float, span: float, color: Color, width: float, flatten: float = 1.0) -> void:
	if radius <= 0.0 or width <= 0.0:
		return
	# Widths rounded to 5% steps: an animated ring reuses a handful of meshes.
	var share := exp(snappedf(log(width / radius), 0.05))
	var key := Vector3(snappedf(span, 0.01), share, flatten)
	var mesh: ArrayMesh = _bands.get(key)
	if mesh == null:
		var full := span >= TAU - 0.001
		var steps := maxi(4, int(ceilf(48.0 * span / TAU)))
		var points := PackedVector2Array()
		for i in steps + (0 if full else 1):
			var a := span * float(i) / float(steps)
			points.append(Vector2(cos(a), sin(a) * flatten))
		mesh = band_mesh(points, share, full)
		_bands[key] = mesh
	canvas.draw_mesh(mesh, null, Transform2D(start, Vector2(radius, radius), 0.0, at), color)

## Line through `points`, for shapes that change too often to keep a mesh.
static func strip(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 2:
		return
	var sides := _band_sides(points, width, false)
	var colors := PackedColorArray([color])
	var no_uvs := PackedVector2Array()
	for i in points.size() - 1:
		var k := i * 2
		canvas.draw_primitive(PackedVector2Array([sides[k], sides[k + 1], sides[k + 3], sides[k + 2]]), colors, no_uvs)

## Reusable mesh of a line of `width` through `points`.
static func band_mesh(points: PackedVector2Array, width: float, closed: bool) -> ArrayMesh:
	var sides := _band_sides(points, width, closed)
	var count := points.size()
	var indices := PackedInt32Array()
	for i in count if closed else count - 1:
		var a := i * 2
		var b := ((i + 1) % count) * 2
		indices.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))
	return _mesh(sides, indices)

## Reusable mesh of the area inside `points` (must be visible from the origin).
static func fill_mesh(points: PackedVector2Array) -> ArrayMesh:
	var vertices := points.duplicate()
	vertices.append(Vector2.ZERO)
	var count := points.size()
	var indices := PackedInt32Array()
	for i in count:
		indices.append_array(PackedInt32Array([count, i, (i + 1) % count]))
	return _mesh(vertices, indices)

## Outer and inner point for each vertex, mitred so joints neither gap nor overlap.
static func _band_sides(points: PackedVector2Array, width: float, closed: bool) -> PackedVector2Array:
	var sides := PackedVector2Array()
	var count := points.size()
	for i in count:
		var before := points[i] - points[posmod(i - 1, count)] if closed or i > 0 else points[1] - points[0]
		var after := points[(i + 1) % count] - points[i] if closed or i < count - 1 else before
		var normal := before.normalized().orthogonal()
		var miter := (normal + after.normalized().orthogonal()).normalized()
		if miter == Vector2.ZERO:
			miter = normal
		# Capped, so a sharp corner doesn't turn into a spike.
		var offset := miter * (width * 0.5 / maxf(0.5, miter.dot(normal)))
		sides.append(points[i] + offset)
		sides.append(points[i] - offset)
	return sides

static func _circle_mesh() -> ArrayMesh:
	if _circle == null:
		var points := PackedVector2Array()
		for i in CIRCLE_POINTS:
			points.append(Vector2.from_angle(TAU * float(i) / float(CIRCLE_POINTS)))
		_circle = fill_mesh(points)
	return _circle

static func _mesh(vertices: PackedVector2Array, indices: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
