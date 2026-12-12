class_name VillageWorld
extends Node3D
## Builds the village the game is played in: sand all round, a grass clearing, a dirt
## road with a lane across it, ten houses with yards, and a forest edge that closes
## the map. Everything is placed by VillageLayout and drawn in batches (PropBatch).

const MODELS: String = "res://assets/models/%s.glb"

## Length of each side of the square the player can walk in.
@export_range(40.0, 400.0, 1.0, "suffix:m") var size: float = 100.0
## The same seed always gives the same village.
@export var layout_seed: int = 20261212
@export var sand_colour: Color = Color(0.78, 0.72, 0.6)
@export var grass_colour: Color = Color(0.42, 0.5, 0.36)
@export var road_colour: Color = Color(0.62, 0.55, 0.44)
## How many of each scattered thing.
@export_range(0, 600, 1) var edge_pines: int = 230
@export_range(0, 600, 1) var far_pines: int = 160
@export_range(0, 200, 1) var village_pines: int = 26
@export_range(0, 200, 1) var big_rocks: int = 12
@export_range(0, 400, 1) var small_rocks: int = 45
@export_range(0, 2000, 1) var grass_tufts: int = 380
@export_range(0, 100, 1) var crates: int = 14

## The ground every solid thing covers, for the horde's map.
var footprints: Array[AABB] = []
var batches: Dictionary[String, PropBatch] = {}


func _ready() -> void:
	var half: float = size / 2.0
	var layout: VillageLayout = VillageLayout.new(layout_seed)
	_add_ground(half)
	for kind: String in ["bld_house_small_a", "bld_house_small_b", "bld_house_long_a"]:
		_add(kind, layout.houses(kind))
	_add("prop_fence_a", layout.fences())
	_add("prop_woodpile_a", layout.woodpiles())
	_add("prop_campfire_a", [VillageLayout.place(-3.0, 21.0, 0.0), VillageLayout.place(23.0, -25.0, 40.0)])
	# The forest edge: big pines first, then young and rust ones between them.
	_add("env_tree_pine_b", layout.scatter(edge_pines * 6 / 10, half - 7.0, half - 0.8, 1.5))
	_add("env_tree_pine_c", layout.scatter(edge_pines * 25 / 100, half - 7.0, half - 0.8, 1.1))
	_add("env_tree_pine_a", layout.scatter(edge_pines * 15 / 100, half - 7.0, half - 0.8, 1.3))
	# Beyond the edge nobody can go: the same trees, for the eye only.
	_add("env_tree_pine_b_far", layout.scatter(far_pines, half + 0.5, half + 14.0, 1.6), false)
	_add("env_rock_a", layout.scatter(big_rocks, 8.0, half - 8.0, 2.2))
	_add("env_tree_pine_b_village", layout.scatter(village_pines / 2, 7.0, half - 8.0, 2.0))
	_add("env_tree_pine_c_village", layout.scatter(village_pines / 2, 7.0, half - 8.0, 1.5))
	_add("prop_crate_a", layout.scatter(crates, 5.0, half - 12.0, 1.2))
	_add("env_rock_b", layout.scatter(small_rocks, 6.0, half - 3.0, 0.8))
	_add("env_grass_tuft_a", layout.scatter(grass_tufts, 3.0, half - 4.0, 0.3, false), false)


## Adds every copy of one model. A name may carry an ending after the model's name
## ("env_tree_pine_b_far") to keep two batches of the same model apart.
func _add(batch_name: String, places: Array[Transform3D], solid: bool = true) -> void:
	var model_name: String = batch_name.trim_suffix("_far").trim_suffix("_village")
	var batch: PropBatch = PropBatch.new()
	batch.name = batch_name.to_pascal_case()
	add_child(batch)
	batch.setup(load(MODELS % model_name) as PackedScene, places, solid)
	footprints.append_array(batch.footprints)
	batches[batch_name] = batch


func _add_ground(half: float) -> void:
	# The floor everyone stands on, wide enough that the camera never sees its end.
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(size + 60.0, 1.0, size + 60.0)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	ground.position.y = -0.5
	ground.add_child(collider)
	add_child(ground)
	_add_flat("Sand", _rectangle(half + 30.0, half + 30.0), 0.0, sand_colour)
	# The grass clearing: an uneven shape a little inside the forest edge.
	var clearing: PackedVector2Array = PackedVector2Array()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed
	for corner: int in 18:
		var angle: float = TAU * float(corner) / 18.0
		var reach: float = (half - 2.0) * rng.randf_range(0.9, 1.04)
		# Square-ish, like the map: stretch the circle towards the corners.
		var stretch: float = 1.0 / maxf(absf(cos(angle)), absf(sin(angle)))
		clearing.append(Vector2(cos(angle), sin(angle)) * reach * lerpf(1.0, stretch, 0.6))
	_add_flat("Grass", clearing, 0.02, grass_colour)
	_add_flat("Road", _rectangle(VillageLayout.ROAD_LENGTH, VillageLayout.ROAD_HALF), 0.04, road_colour)
	_add_flat("Lane", _rectangle(VillageLayout.ROAD_HALF, VillageLayout.LANE_LENGTH), 0.045, road_colour)


static func _rectangle(half_x: float, half_z: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-half_x, -half_z), Vector2(half_x, -half_z), Vector2(half_x, half_z), Vector2(-half_x, half_z)])


## A flat coloured shape lying on the ground at height `y`. It is only looked at.
func _add_flat(flat_name: String, outline: PackedVector2Array, y: float, colour: Color) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in outline:
		points.append(Vector3(corner.x, y, corner.y))
		normals.append(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(outline)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var flat: MeshInstance3D = MeshInstance3D.new()
	flat.name = flat_name
	flat.mesh = mesh
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flat)
