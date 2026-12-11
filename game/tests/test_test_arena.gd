extends GutTest
## Tests for the grey test arena (scenes/maps/test_arena.tscn).

const SCENE_PATH: String = "res://scenes/maps/test_arena.tscn"
const Arena: GDScript = preload("res://scripts/maps/test_arena.gd")
const MIN_SIZE: Vector3 = Vector3(1.5, 1.0, 1.5)
const MAX_SIZE: Vector3 = Vector3(6.0, 3.0, 6.0)


func _layout(seed_value: int) -> Array[AABB]:
	return Arena.call("obstacle_layout", 60, 100.0, 6.0, MIN_SIZE, MAX_SIZE, seed_value)


func test_layout_is_the_same_every_time() -> void:
	assert_eq(_layout(7), _layout(7), "same seed, same arena")
	assert_ne(_layout(7), _layout(8), "another seed, another arena")


func test_layout_has_the_wanted_number_of_boxes() -> void:
	assert_eq(_layout(7).size(), 60)


func test_boxes_stay_inside_the_arena_and_off_the_start() -> void:
	for box: AABB in _layout(7):
		assert_gte(box.position.x, -50.0)
		assert_lte(box.end.x, 50.0)
		assert_gte(box.position.z, -50.0)
		assert_lte(box.end.z, 50.0)
		assert_eq(box.position.y, 0.0, "boxes stand on the ground")
		var centre: Vector3 = box.get_center()
		assert_gt(Vector2(centre.x, centre.z).length(), 6.0, "the start area is clear")


func test_scene_builds_ground_player_camera_and_controls() -> void:
	var arena: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(arena)
	assert_not_null(arena.get_node_or_null("Ground"), "there is ground")
	assert_not_null(arena.get_node_or_null("WallNorth"), "there are walls")
	assert_not_null(arena.get_node_or_null("Obstacle0"), "there are obstacles")
	var player: Player = arena.get("player") as Player
	var camera: FollowCamera = arena.get("camera") as FollowCamera
	assert_not_null(player, "there is a player")
	assert_eq(camera.target, player, "the camera follows the player")
	assert_true(camera.current, "the follow camera is the active camera")
	assert_not_null(arena.get("touch_controls"), "there are touch controls")


func test_player_stands_on_the_ground_and_can_run() -> void:
	var arena: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(arena)
	var player: Player = arena.get("player") as Player
	Input.action_press("move_up")
	await wait_physics_frames(40)
	Input.action_release("move_up")
	assert_almost_eq(player.global_position.y, 0.0, 0.1, "the player does not fall through")
	assert_lt(player.global_position.z, -1.0, "the player ran away from the camera")


func test_real_models_stand_in_the_arena_and_block_the_horde() -> void:
	var arena: Node3D = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(arena)
	var props: ArenaProps = arena.get("props") as ArenaProps
	assert_eq(props.get_child_count(), ArenaProps.LAYOUT.size(), "two houses and six crates")
	assert_eq(props.footprints.size(), ArenaProps.LAYOUT.size(), "each one covers some ground")
	var horde: HordeManager = arena.get("horde") as HordeManager
	assert_true(horde.field.is_blocked_at(Vector3(-11.0, 0.0, -9.0)), "zombies cannot walk through the house")
	assert_true(horde.field.is_blocked_at(Vector3(-6.0, 0.0, -5.5)), "nor through a crate")
	for node: Node in arena.get_children():
		if String(node.name).begins_with("Obstacle"):
			var spot: Vector3 = (node as Node3D).position
			for taken: AABB in props.footprints:
				assert_false(taken.has_point(Vector3(spot.x, taken.get_center().y, spot.z)), "no grey box inside a model")


func test_a_turned_box_covers_its_turned_ground() -> void:
	var quarter_turn: Transform3D = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(10.0, 1.4, 0.0))
	var ground: AABB = ArenaProps.covered_ground(quarter_turn, Vector3(6.0, 2.8, 4.0))
	assert_almost_eq(ground.size, Vector3(4.0, 2.8, 6.0), Vector3.ONE * 0.001, "6 by 4 becomes 4 by 6")
	assert_almost_eq(ground.get_center(), Vector3(10.0, 1.4, 0.0), Vector3.ONE * 0.001)
