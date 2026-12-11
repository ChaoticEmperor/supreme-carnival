class_name ArenaProps
extends Node3D
## Puts the first real models into the grey test arena (two houses, crates,
## pines and rocks) and reports the ground each one covers, so that the grey boxes and the
## zombies keep clear of them.

const HOUSE: PackedScene = preload("res://assets/models/bld_house_small_a.glb")
const CRATE: PackedScene = preload("res://assets/models/prop_crate_a.glb")
const PINE: PackedScene = preload("res://assets/models/env_tree_pine_a.glb")
const ROCK: PackedScene = preload("res://assets/models/env_rock_a.glb")

## Where the models stand: the model, its position, and its turn in degrees.
const LAYOUT: Array[Array] = [
	[HOUSE, Vector3(-11.0, 0.0, -9.0), 0.0],
	[HOUSE, Vector3(13.0, 0.0, 7.0), 90.0],
	[CRATE, Vector3(-6.0, 0.0, -5.5), 0.0],
	[CRATE, Vector3(-4.9, 0.0, -5.6), 12.0],
	[CRATE, Vector3(-5.4, 0.0, -4.5), -8.0],
	[CRATE, Vector3(8.5, 0.0, 3.0), 20.0],
	[CRATE, Vector3(9.0, 0.0, 12.0), 0.0],
	[CRATE, Vector3(4.0, 0.0, -9.0), 35.0],
	[PINE, Vector3(-3.0, 0.0, -13.0), 0.0],
	[PINE, Vector3(2.5, 0.0, -15.0), 40.0],
	[PINE, Vector3(-16.0, 0.0, 2.0), 15.0],
	[PINE, Vector3(-14.0, 0.0, 6.5), 70.0],
	[PINE, Vector3(-7.0, 0.0, 9.0), 25.0],
	[PINE, Vector3(5.0, 0.0, 14.0), 55.0],
	[PINE, Vector3(16.0, 0.0, -6.0), 10.0],
	[PINE, Vector3(9.0, 0.0, -4.0), 80.0],
	[PINE, Vector3(-2.0, 0.0, 5.5), 35.0],
	[ROCK, Vector3(-9.0, 0.0, 3.0), 20.0],
	[ROCK, Vector3(6.5, 0.0, -12.0), 110.0],
	[ROCK, Vector3(1.5, 0.0, 9.5), 200.0],
	[ROCK, Vector3(15.0, 0.0, -1.0), 60.0],
]

var footprints: Array[AABB] = []


func _ready() -> void:
	for entry: Array in LAYOUT:
		place(entry[0] as PackedScene, entry[1] as Vector3, entry[2] as float)


## Adds one model and remembers the ground its collision box covers.
func place(model: PackedScene, at: Vector3, turn_degrees: float) -> Node3D:
	var instance: Node3D = model.instantiate() as Node3D
	instance.position = at
	instance.rotation_degrees.y = turn_degrees
	add_child(instance)
	for node: Node in instance.find_children("*", "CollisionShape3D", true, false):
		var collider: CollisionShape3D = node as CollisionShape3D
		var box: BoxShape3D = collider.shape as BoxShape3D
		if box != null:
			footprints.append(covered_ground(collider.global_transform, box.size))
	return instance


## The upright box that holds a turned box: what a grid has to block for it.
static func covered_ground(place: Transform3D, size: Vector3) -> AABB:
	var half: Vector3 = size / 2.0
	var bounds: AABB = AABB(place * Vector3(-half.x, -half.y, -half.z), Vector3.ZERO)
	for x: float in [-half.x, half.x]:
		for y: float in [-half.y, half.y]:
			for z: float in [-half.z, half.z]:
				bounds = bounds.expand(place * Vector3(x, y, z))
	return bounds
