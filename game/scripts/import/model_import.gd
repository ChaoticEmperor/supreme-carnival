@tool
extends EditorScenePostImport
## Runs inside Godot every time a model (.glb) is imported. It is set as the
## default import script in project.godot.
##
## 1. All visible parts are joined into one mesh named <model>_mesh with the one
##    shared palette material, which shows the colours stored on the model's
##    corners. (Godot would otherwise draw every part separately, each with its
##    own plain material.)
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
	var visuals: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
	if String(scene.name).begins_with("chr_"):
		# A character's parts stay separate: each one is a bone that the game poses.
		for node: Node in visuals:
			var part: MeshInstance3D = node as MeshInstance3D
			var alone: Array[Node] = [part]
			part.mesh = merged_mesh(alone, false)
	elif not visuals.is_empty():
		# All visible parts become one mesh, so a model costs one draw call, not one per part.
		var merged: MeshInstance3D = MeshInstance3D.new()
		merged.name = String(scene.name) + "_mesh"
		merged.mesh = merged_mesh(visuals)
		for node: Node in visuals:
			node.get_parent().remove_child(node)
			node.queue_free()
		scene.add_child(merged)
		merged.owner = scene
	for node: Node in scene.find_children("*", "CollisionShape3D", true, false):
		var collider: CollisionShape3D = node as CollisionShape3D
		var box: BoxShape3D = box_for(collider.shape)
		if box != null:
			collider.position += box.get_meta("centre", Vector3.ZERO)
			box.remove_meta("centre")
			collider.shape = box
	return scene


## One mesh made of every surface of the given parts, each moved to where its part
## stands (unless `move_into_place` is false), with corner colours as screen (sRGB) values and the palette material.
static func merged_mesh(parts: Array[Node], move_into_place: bool = true) -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colours: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	for node: Node in parts:
		var part: MeshInstance3D = node as MeshInstance3D
		var place: Transform3D = part.transform if move_into_place else Transform3D.IDENTITY
		for surface: int in part.mesh.get_surface_count():
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			var first: int = points.size()
			for point: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				points.append(place * point)
			for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
				normals.append((place.basis * normal).normalized())
			var stored: Variant = arrays[Mesh.ARRAY_COLOR]
			for index: int in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				colours.append((stored as PackedColorArray)[index].linear_to_srgb() if stored != null else Color.WHITE)
			for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				indices.append(first + index)
	var arrays_out: Array = []
	arrays_out.resize(Mesh.ARRAY_MAX)
	arrays_out[Mesh.ARRAY_VERTEX] = points
	arrays_out[Mesh.ARRAY_NORMAL] = normals
	arrays_out[Mesh.ARRAY_COLOR] = colours
	arrays_out[Mesh.ARRAY_INDEX] = indices
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_out)
	result.surface_set_material(0, PALETTE_MATERIAL)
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
