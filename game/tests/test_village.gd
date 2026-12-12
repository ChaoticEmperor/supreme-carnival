extends GutTest
## Tests for the village map (scenes/maps/village.tscn, village_world.gd, village_layout.gd, prop_batch.gd).

const SCENE_PATH: String = "res://scenes/maps/village.tscn"


func test_the_same_seed_gives_the_same_village() -> void:
	var first: Array[Transform3D] = VillageLayout.new(5).scatter(40, 10.0, 40.0, 1.5)
	var again: Array[Transform3D] = VillageLayout.new(5).scatter(40, 10.0, 40.0, 1.5)
	var other: Array[Transform3D] = VillageLayout.new(6).scatter(40, 10.0, 40.0, 1.5)
	assert_eq(first.size(), 40)
	assert_eq(first, again)
	assert_ne(first, other)


func test_scattered_things_keep_off_the_road_the_houses_and_each_other() -> void:
	var places: Array[Transform3D] = VillageLayout.new(1).scatter(120, 4.0, 45.0, 1.5)
	for index: int in places.size():
		var spot: Vector3 = places[index].origin
		assert_false(VillageLayout.on_road(spot.x, spot.z), "not on the road")
		assert_gt(Vector2(spot.x, spot.z).length(), 4.0, "not where the player starts")
		for house: Vector3 in VillageLayout.HOUSES:
			assert_gt(Vector2(spot.x - house.x, spot.z - house.y).length(), VillageLayout.HOUSE_CLEAR, "not inside a house")
		for other: int in index:
			assert_gt(spot.distance_to(places[other].origin), 1.49, "not inside each other")


func test_there_are_ten_houses_and_no_two_overlap() -> void:
	assert_eq(VillageLayout.HOUSES.size(), 10)
	for a: int in VillageLayout.HOUSES.size():
		for b: int in a:
			var gap: Vector3 = VillageLayout.HOUSES[a] - VillageLayout.HOUSES[b]
			assert_gt(Vector2(gap.x, gap.y).length(), 9.0)


func test_a_batch_draws_every_copy_at_once_and_blocks_where_each_stands() -> void:
	var batch: PropBatch = PropBatch.new()
	add_child_autofree(batch)
	var places: Array[Transform3D] = [VillageLayout.place(0.0, 0.0, 0.0), VillageLayout.place(10.0, 0.0, 90.0), VillageLayout.place(-8.0, 3.0, 0.0)]
	batch.setup(load("res://assets/models/prop_crate_a.glb") as PackedScene, places)
	assert_eq((batch.get_node("Look") as MultiMeshInstance3D).multimesh.instance_count, 3)
	assert_eq(batch.get_node("Body").get_child_count(), 3, "one collision box per crate")
	assert_eq(batch.footprints.size(), 3)
	assert_true(batch.footprints[1].has_point(Vector3(10.0, 0.4, 0.0)))
	var grass: PropBatch = PropBatch.new()
	add_child_autofree(grass)
	grass.setup(load("res://assets/models/env_grass_tuft_a.glb") as PackedScene, places, false)
	assert_null(grass.get_node_or_null("Body"), "grass blocks nothing")


func test_a_turned_box_covers_its_turned_ground() -> void:
	var quarter_turn: Transform3D = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(10.0, 1.4, 0.0))
	var ground: AABB = PropBatch.covered_ground(quarter_turn, Vector3(6.0, 2.8, 4.0))
	assert_almost_eq(ground.size, Vector3(4.0, 2.8, 6.0), Vector3.ONE * 0.001, "6 by 4 becomes 4 by 6")
	assert_almost_eq(ground.get_center(), Vector3(10.0, 1.4, 0.0), Vector3.ONE * 0.001)


func test_the_scene_builds_the_world_player_camera_and_controls() -> void:
	var village: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(village)
	var world: VillageWorld = village.get("world") as VillageWorld
	assert_not_null(world.get_node_or_null("Ground"), "there is ground")
	assert_not_null(village.get_node_or_null("WallNorth"), "there are walls at the edge")
	var houses: int = 0
	for kind: String in ["bld_house_small_a", "bld_house_small_b", "bld_house_long_a"]:
		assert_gte(world.batches[kind].count, 3, "at least three of each kind of house")
		houses += world.batches[kind].count
	assert_eq(houses, 10)
	assert_gt(world.batches["env_tree_pine_b"].count, 100, "a forest edge")
	assert_gt(world.batches["env_grass_tuft_a"].count, 300)
	assert_lt(world.get_child_count(), 30, "a few batches, not a node per tree")
	var player: Player = village.get("player") as Player
	var camera: FollowCamera = village.get("camera") as FollowCamera
	assert_eq(camera.target, player, "the camera follows the player")
	assert_true(camera.current)
	assert_not_null(village.get("touch_controls"))


func test_the_player_stands_on_the_ground_and_can_run_along_the_lane() -> void:
	var village: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(village)
	var player: Player = village.get("player") as Player
	Input.action_press("move_up")
	await wait_physics_frames(60)
	Input.action_release("move_up")
	assert_almost_eq(player.global_position.y, 0.0, 0.1, "the player does not fall through")
	assert_lt(player.global_position.z, -2.0, "the player ran up the lane")


func test_houses_and_trees_block_the_horde_and_the_road_is_free() -> void:
	var village: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(village)
	var horde: HordeManager = village.get("horde") as HordeManager
	for house: Vector3 in VillageLayout.HOUSES:
		assert_true(horde.field.is_blocked_at(Vector3(house.x, 0.0, house.y)), "zombies cannot walk through a house")
	for x: float in [-38.0, -20.0, 0.0, 20.0, 38.0]:
		assert_false(horde.field.is_blocked_at(Vector3(x, 0.0, 0.0)), "the road is open at x = %s" % x)
	var waves: WaveDirector = village.get("waves") as WaveDirector
	for step: int in 20:
		var index: int = waves.spawn_at_edge()
		assert_false(horde.field.is_blocked_at(horde.positions[index]), "nobody appears inside a tree")
