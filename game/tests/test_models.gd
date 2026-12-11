extends GutTest
## Tests for the models built by Sculta and imported by Godot (assets/models/),
## and for the import script that prepares them (scripts/import/model_import.gd).

const MODELS_DIR: String = "res://assets/models"
const PALETTE_MATERIAL: Material = preload("res://assets/materials/palette.tres")
const ModelImport: GDScript = preload("res://scripts/import/model_import.gd")


func _model_paths() -> PackedStringArray:
	var paths: PackedStringArray = []
	for file: String in DirAccess.get_files_at(MODELS_DIR):
		if file.ends_with(".glb"):
			paths.append(MODELS_DIR.path_join(file))
	return paths


func test_there_are_models() -> void:
	assert_true(_model_paths().has("res://assets/models/prop_crate_a.glb"), "the crate is in the game")


func test_every_visible_part_uses_the_one_palette_material() -> void:
	for path: String in _model_paths():
		var scene: Node = (load(path) as PackedScene).instantiate()
		autofree(scene)
		var parts: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
		if path.get_file().begins_with("chr_"):
			assert_gt(parts.size(), 1, "%s keeps one part per bone" % path)
		else:
			assert_eq(parts.size(), 1, "%s is one mesh, so it costs one draw call" % path)
		for part: Node in parts:
			var mesh: Mesh = (part as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				assert_eq(mesh.surface_get_material(surface), PALETTE_MATERIAL, "%s, part %s" % [path, part.name])
				assert_not_null(mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR], "%s, part %s has colours" % [path, part.name])


func test_no_part_is_plain_white() -> void:
	# White is what a face shows after it lost its colour.
	for path: String in _model_paths():
		var scene: Node = (load(path) as PackedScene).instantiate()
		autofree(scene)
		for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
			var colours: PackedColorArray = (part as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			assert_false(colours.has(Color.WHITE), "%s, part %s" % [path, part.name])


func test_the_crate_blocks_with_a_plain_box() -> void:
	var crate: Node = (load("res://assets/models/prop_crate_a.glb") as PackedScene).instantiate()
	autofree(crate)
	var colliders: Array[Node] = crate.find_children("*", "CollisionShape3D", true, false)
	assert_eq(colliders.size(), 1)
	var collider: CollisionShape3D = colliders[0] as CollisionShape3D
	assert_true(collider.shape is BoxShape3D, "a cheap box, not a triangle shape")
	assert_almost_eq((collider.shape as BoxShape3D).size, Vector3(1.0, 0.9, 1.0), Vector3.ONE * 0.001)
	assert_almost_eq(collider.position.y, 0.45, 0.001, "standing on the ground")
	assert_true(collider.get_parent() is StaticBody3D)


func test_the_crate_lid_has_the_palette_colour_on_screen() -> void:
	var crate: Node = (load("res://assets/models/prop_crate_a.glb") as PackedScene).instantiate()
	autofree(crate)
	var boards: MeshInstance3D = crate.find_child("prop_crate_a_mesh", true, false) as MeshInstance3D
	var colours: PackedColorArray = boards.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var lid: Color = Color(0.66, 0.54, 0.38)
	var found: bool = false
	for colour: Color in colours:
		if absf(colour.r - lid.r) < 0.01 and absf(colour.g - lid.g) < 0.01 and absf(colour.b - lid.b) < 0.01:
			found = true
	assert_true(found, "the lid's colour is stored as the screen value, not the darker linear one")


func test_only_plain_boxes_become_box_shapes() -> void:
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(2.0, 1.0, 3.0)
	var box: BoxShape3D = ModelImport.call("box_for", box_mesh.create_trimesh_shape())
	assert_almost_eq(box.size, Vector3(2.0, 1.0, 3.0), Vector3.ONE * 0.001)
	var ball: SphereMesh = SphereMesh.new()
	assert_null(ModelImport.call("box_for", ball.create_trimesh_shape()), "a ball is not a box")
