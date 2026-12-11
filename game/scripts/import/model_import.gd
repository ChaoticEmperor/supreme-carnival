@tool
extends EditorScenePostImport
## Runs inside Godot every time a model (.glb) is imported. It is set as the
## default import script in project.godot.
##
## 1. Every visible part gets the one shared palette material, which shows the
##    colours stored on the model's corners. (Godot would otherwise give each
##    part its own plain material.)
## 2. The stored colours are changed from linear light to screen (sRGB) values.
##    A model file stores them in linear light, but Godot's Compatibility
##    renderer shows corner colours as they are, which made everything far too
##    dark. The material says its corner colours are sRGB, so the Mobile
##    renderer converts them back for its lighting.
## 3. A collision part that is a plain box gets a cheap box shape instead of
##    the exact triangle shape Godot makes by default.

const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")
## How far a collision part's corners may be from a perfect box and still count as one.
const BOX_TOLERANCE: float = 0.001


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var visual: MeshInstance3D = node as MeshInstance3D
		visual.mesh = with_screen_colours(visual.mesh)
	for node: Node in scene.find_children("*", "CollisionShape3D", true, false):
		var collider: CollisionShape3D = node as CollisionShape3D
		var box: BoxShape3D = box_for(collider.shape)
		if box != null:
			collider.position += box.get_meta("centre", Vector3.ZERO)
			box.remove_meta("centre")
			collider.shape = box
	return scene


## A copy of `mesh` whose corner colours are screen (sRGB) values, with the
## palette material on every surface.
static func with_screen_colours(mesh: Mesh) -> ArrayMesh:
	var result: ArrayMesh = ArrayMesh.new()
	result.resource_name = mesh.resource_name
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var colours: Variant = arrays[Mesh.ARRAY_COLOR]
		if colours != null:
			var converted: PackedColorArray = colours as PackedColorArray
			for index: int in converted.size():
				converted[index] = converted[index].linear_to_srgb()
			arrays[Mesh.ARRAY_COLOR] = converted
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(surface, PALETTE_MATERIAL)
	return result


## A box shape that covers `shape` exactly, or null if `shape` is not a plain box.
## The box's centre is stored in its "centre" meta value.
static func box_for(shape: Shape3D) -> BoxShape3D:
	var concave: ConcavePolygonShape3D = shape as ConcavePolygonShape3D
	if concave == null:
		return null
	var points: PackedVector3Array = concave.get_faces()
	if points.is_empty():
		return null
	var bounds: AABB = AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		bounds = bounds.expand(point)
	# A box has no corner anywhere but on the eight corners of its bounds.
	for point: Vector3 in points:
		for axis: int in 3:
			var from_low: float = absf(point[axis] - bounds.position[axis])
			var from_high: float = absf(point[axis] - bounds.end[axis])
			if minf(from_low, from_high) > BOX_TOLERANCE:
				return null
	var box: BoxShape3D = BoxShape3D.new()
	box.size = bounds.size
	box.set_meta("centre", bounds.get_center())
	return box
