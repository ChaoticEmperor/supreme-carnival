extends GutTest
## Tests for the player (scenes/player/player.tscn, scripts/player/player.gd).

const SCENE_PATH: String = "res://scenes/player/player.tscn"
const STEP: float = 1.0 / 60.0


func after_each() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)


func test_speeds_up_towards_the_stick() -> void:
	var velocity: Vector3 = Player.next_flat_velocity(Vector3.ZERO, Vector2(1.0, 0.0), 6.0, 40.0, STEP)
	assert_almost_eq(velocity.x, 40.0 * STEP, 0.001, "one step of acceleration")
	assert_eq(velocity.z, 0.0)


func test_never_faster_than_top_speed() -> void:
	var velocity: Vector3 = Vector3.ZERO
	for i: int in 120:
		velocity = Player.next_flat_velocity(velocity, Vector2(1.0, 1.0), 6.0, 40.0, STEP)
	assert_almost_eq(velocity.length(), 6.0, 0.001, "diagonal is not faster")


func test_stick_up_moves_away_from_the_camera() -> void:
	var velocity: Vector3 = Player.next_flat_velocity(Vector3.ZERO, Vector2(0.0, -1.0), 6.0, 40.0, STEP)
	assert_lt(velocity.z, 0.0, "up on the stick is -Z in the world")


func test_stops_when_the_stick_is_released() -> void:
	var velocity: Vector3 = Vector3(6.0, 0.0, 0.0)
	for i: int in 60:
		velocity = Player.next_flat_velocity(velocity, Vector2.ZERO, 6.0, 40.0, STEP)
	assert_eq(velocity, Vector3.ZERO)


func test_falling_speed_is_ignored_by_ground_movement() -> void:
	var velocity: Vector3 = Player.next_flat_velocity(Vector3(0.0, -9.0, 0.0), Vector2.ZERO, 6.0, 40.0, STEP)
	assert_eq(velocity.y, 0.0, "the result is flat")


func test_scene_builds_a_capsule_body() -> void:
	var player: Player = (load(SCENE_PATH) as PackedScene).instantiate() as Player
	add_child_autofree(player)
	var collider: CollisionShape3D = player.get_node("Collider") as CollisionShape3D
	assert_true(collider.shape is CapsuleShape3D, "the collider is a capsule")
	assert_almost_eq(collider.position.y, player.body_height / 2.0, 0.001, "the capsule stands on the origin")
	assert_not_null(player.get_node_or_null("Body/View/Character/Skeleton3D/Chest"), "the model is shown, part by part")


func test_player_moves_when_an_action_is_held() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(50.0, 1.0, 50.0)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	floor_body.add_child(floor_collider)
	floor_body.position.y = -0.5
	add_child_autofree(floor_body)
	var player: Player = (load(SCENE_PATH) as PackedScene).instantiate() as Player
	add_child_autofree(player)
	Input.action_press("move_right")
	await wait_physics_frames(30)
	assert_gt(player.global_position.x, 1.0, "half a second of running moves it over a metre")
	assert_almost_eq(player.global_position.y, 0.0, 0.1, "it stays on the floor")
