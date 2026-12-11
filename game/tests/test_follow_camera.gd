extends GutTest
## Tests for the follow camera (scripts/camera/follow_camera.gd).


func test_smoothing_moves_part_of_the_way() -> void:
	var point: Vector3 = FollowCamera.smoothed(Vector3.ZERO, Vector3(10.0, 0.0, 0.0), 6.0, 1.0 / 60.0)
	assert_between(point.x, 0.5, 2.0, "one frame covers a small part of the gap")


func test_smoothing_is_the_same_at_any_frame_rate() -> void:
	var slow: Vector3 = FollowCamera.smoothed(Vector3.ZERO, Vector3(10.0, 0.0, 0.0), 6.0, 1.0 / 30.0)
	var fast: Vector3 = Vector3.ZERO
	for i: int in 2:
		fast = FollowCamera.smoothed(fast, Vector3(10.0, 0.0, 0.0), 6.0, 1.0 / 60.0)
	assert_almost_eq(slow.x, fast.x, 0.001)


func test_snaps_above_the_target_and_looks_at_it() -> void:
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	target.global_position = Vector3(20.0, 0.0, -5.0)
	var camera: FollowCamera = FollowCamera.new()
	camera.target = target
	add_child_autofree(camera)
	assert_almost_eq(camera.global_position, target.global_position + camera.offset, Vector3.ONE * 0.001)
	var to_target: Vector3 = (target.global_position - camera.global_position).normalized()
	assert_gt(to_target.dot(-camera.global_basis.z), 0.999, "the camera points at the target")


func test_follows_a_moving_target() -> void:
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	var camera: FollowCamera = FollowCamera.new()
	camera.target = target
	add_child_autofree(camera)
	target.global_position = Vector3(8.0, 0.0, 0.0)
	await wait_seconds(1.0)
	assert_almost_eq(camera.global_position.x, 8.0, 0.5, "the camera caught up within a second")


func test_shake_starts_and_fades_out() -> void:
	var camera: FollowCamera = FollowCamera.new()
	camera.shake_fade_time = 0.1
	add_child_autofree(camera)
	camera.shake(0.5)
	assert_true(camera.is_shaking())
	await wait_seconds(0.3)
	assert_false(camera.is_shaking(), "the shake ends by itself")


func test_the_view_leads_towards_where_the_player_faces() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(player)
	player.face(Vector3.RIGHT, true)
	var camera: FollowCamera = FollowCamera.new()
	camera.target = player
	add_child_autofree(camera)
	assert_almost_eq(camera.wanted_lead(), Vector3.RIGHT * camera.look_ahead, Vector3.ONE * 0.01)
	assert_almost_eq(camera.global_position.x, player.global_position.x + camera.look_ahead, 0.01)
	camera.look_ahead = 0.0
	assert_eq(camera.wanted_lead(), Vector3.ZERO, "and can be switched off")
