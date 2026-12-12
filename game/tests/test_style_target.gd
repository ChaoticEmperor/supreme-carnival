extends GutTest
## Tests for the style target scene, the water and the palette (docs/STYLE_BIBLE.md).

const SCENE_PATH: String = "res://scenes/style_target.tscn"


func test_the_scene_holds_what_the_style_bible_asks_for() -> void:
	var scene: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(scene)
	var batches: Dictionary = scene.get("batches")
	assert_eq((batches["bld_cottage_a"] as PropBatch).count, 1, "one updated house")
	assert_gte((batches["env_cliff_a"] as PropBatch).count, 1, "a cliff")
	assert_gte((batches["env_tree_pine_d"] as PropBatch).count + (batches["env_tree_pine_e"] as PropBatch).count, 2, "two or three pines")
	assert_eq((batches["env_bush_a"] as PropBatch).count, 2, "two autumn bushes")
	assert_gte((batches["prop_dock_a"] as PropBatch).count, 1, "a dock")
	assert_not_null(scene.get_node_or_null("Water"), "water")
	assert_not_null(scene.get_node_or_null("Sun"))
	assert_true((scene.get_node("Camera") as Camera3D).current)
	var ambient: Color = (scene.get_node("World") as WorldEnvironment).environment.ambient_light_color
	assert_gt(ambient.b, ambient.r, "the sky's light is cool, so shadows read blue")
	var sun: DirectionalLight3D = scene.get_node("Sun") as DirectionalLight3D
	assert_gt(sun.light_color.r, sun.light_color.b, "the sun is warm")


func test_the_island_study_is_put_together_from_batched_models() -> void:
	var scene: Node3D = (load("res://scenes/island_study.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(scene)
	var batches: Dictionary = scene.get("batches")
	for model: String in ["bld_stilt_house_a", "bld_stilt_hut_a", "bld_hut_flat_a", "prop_water_tower_a", "prop_umbrella_a", "prop_pergola_a", "prop_buoy_a"]:
		assert_eq((batches[model] as PropBatch).count, 1, "one %s" % model)
	assert_eq((batches["env_crag_a"] as PropBatch).count, 2, "the crag and its foot")
	assert_gte((batches["env_palm_a"] as PropBatch).count + (batches["env_palm_b"] as PropBatch).count + (batches["env_palm_c"] as PropBatch).count, 6, "palms")
	assert_gte((batches["env_shore_a"] as PropBatch).count + (batches["env_shore_b"] as PropBatch).count, 8, "a rim of shore rocks")
	var camera: Camera3D = scene.get_node("Camera") as Camera3D
	assert_eq(camera.projection, Camera3D.PROJECTION_ORTHOGONAL, "seen without perspective, as the picture is")
	assert_not_null(scene.get_node_or_null("Lagoon"))
	assert_not_null(scene.get_node_or_null("Island"))


func test_water_knows_how_far_each_corner_is_from_the_shore() -> void:
	var island: PackedVector2Array = PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)])
	assert_eq(WaterPlane.distance_to_shore(Vector2.ZERO, island), 0.0, "inside the land")
	assert_almost_eq(WaterPlane.distance_to_shore(Vector2(8.0, 0.0), island), 3.0, 0.001)
	assert_almost_eq(WaterPlane.distance_to_shore(Vector2(8.0, 9.0), island), 5.0, 0.001, "measured to the corner")
	var water: WaterPlane = WaterPlane.new()
	water.size = 40.0
	water.cell = 4.0
	water.deep_distance = 10.0
	add_child_autofree(water)
	water.build(island)
	var colours: PackedColorArray = water.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_eq(colours.size(), 11 * 11)
	assert_eq(colours[0].r, 1.0, "the far corner is deep water")
	assert_eq(colours[5 * 11 + 5].r, 0.0, "the middle is on the shore")
	assert_true(water.mesh.surface_get_material(0) is ShaderMaterial)


func test_the_games_palette_is_the_models_palette() -> void:
	var path: String = ProjectSettings.globalize_path("res://").path_join("../art_src/lib/palette.sculta")
	if not FileAccess.file_exists(path):
		pass_test("the models' palette is not on this machine (an exported game)")
		return
	var pattern: RegEx = RegEx.create_from_string("(?m)^def pal_(\\w+)\\(\\) = \\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)")
	var found: Array[RegExMatch] = pattern.search_all(FileAccess.get_file_as_string(path))
	assert_gt(found.size(), 50)
	var constants: Dictionary = (load("res://scripts/data/palette.gd") as GDScript).get_script_constant_map()
	for entry: RegExMatch in found:
		var colour_name: String = entry.get_string(1).to_upper()
		assert_true(constants.has(colour_name), "Palette.%s exists" % colour_name)
		var wanted: Color = Color(entry.get_string(2).to_float(), entry.get_string(3).to_float(), entry.get_string(4).to_float())
		assert_true((constants.get(colour_name, Color.BLACK) as Color).is_equal_approx(wanted), "Palette.%s is the model's colour" % colour_name)
