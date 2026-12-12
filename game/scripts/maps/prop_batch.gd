class_name PropBatch
extends Node3D
## Every copy of one model on the map: all of them drawn in one batch, and one
## still body that holds a collision box for each copy. So a forest of two hundred
## pines costs one draw call, not two hundred.

## The ground each solid copy covers, for the horde's map.
var footprints: Array[AABB] = []
var count: int = 0


## Places the copies. `solid` false leaves out the collision (scenery nobody can reach,
## or grass that nothing bumps into).
func setup(model: PackedScene, places: Array[Transform3D], solid: bool = true) -> void:
	count = places.size()
	var sample: Node3D = model.instantiate() as Node3D
	var visual: MeshInstance3D = null
	for node: Node in sample.find_children("*", "MeshInstance3D", true, false):
		visual = node as MeshInstance3D
	if visual != null:
		var batch: MultiMesh = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = visual.mesh
		batch.instance_count = places.size()
		var inside: Transform3D = _place_in(sample, visual)
		for index: int in places.size():
			batch.set_instance_transform(index, places[index] * inside)
		var drawer: MultiMeshInstance3D = MultiMeshInstance3D.new()
		drawer.name = "Look"
		drawer.multimesh = batch
		add_child(drawer)
	if solid:
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Body"
		add_child(body)
		for node: Node in sample.find_children("*", "CollisionShape3D", true, false):
			var collider: CollisionShape3D = node as CollisionShape3D
			var inside: Transform3D = _place_in(sample, collider)
			for place: Transform3D in places:
				var copy: CollisionShape3D = CollisionShape3D.new()
				copy.shape = collider.shape
				copy.transform = place * inside
				body.add_child(copy)
				var box: BoxShape3D = collider.shape as BoxShape3D
				if box != null:
					footprints.append(covered_ground(copy.transform, box.size))
	sample.free()


## Where a node sits inside its model, measured from the model's own origin.
static func _place_in(model: Node3D, node: Node3D) -> Transform3D:
	var place: Transform3D = Transform3D.IDENTITY
	var step: Node = node
	while step != model and step != null:
		if step is Node3D:
			place = (step as Node3D).transform * place
		step = step.get_parent()
	return place


## The upright box that holds a turned box: what a grid has to block for it.
static func covered_ground(place: Transform3D, size: Vector3) -> AABB:
	var half: Vector3 = size / 2.0
	var bounds: AABB = AABB(place * Vector3(-half.x, -half.y, -half.z), Vector3.ZERO)
	for x: float in [-half.x, half.x]:
		for y: float in [-half.y, half.y]:
			for z: float in [-half.z, half.z]:
				bounds = bounds.expand(place * Vector3(x, y, z))
	return bounds
