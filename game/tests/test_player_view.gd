extends GutTest
## Tests for the player's model and its animations (scripts/player/player_view.gd).

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var _player: Player


func before_each() -> void:
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(40.0, 1.0, 40.0)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.add_child(floor_collider)
	floor_body.position.y = -0.5
	add_child_autofree(floor_body)
	_player = PLAYER_SCENE.instantiate() as Player
	add_child_autofree(_player)


func after_each() -> void:
	Input.action_release("move_right")


func test_the_player_is_a_woodcutter_from_the_kit_on_his_own_skeleton() -> void:
	var character: ModularCharacter = _player.view.character
	assert_eq(character.look["archetype"], "woodcutter")
	assert_eq(character.skeleton.get_bone_count(), 15)
	assert_true((character.look["parts"] as PackedStringArray).has("head__hat_cap"))
	assert_true((character.look["parts"] as PackedStringArray).has("chest__backpack"))
	assert_eq(character.parts_on("head").size(), 4, "head, brow, hair and cap")


func test_it_stands_still_then_runs_then_stands_again() -> void:
	await wait_physics_frames(5)
	assert_eq(_player.view.current, "idle")
	Input.action_press("move_right")
	await wait_physics_frames(15)
	assert_eq(_player.view.current, "run")
	Input.action_release("move_right")
	await wait_seconds(0.5)
	assert_eq(_player.view.current, "idle")


func test_a_swing_plays_the_axe_clip_and_then_returns() -> void:
	_player.combat.melee.swing(Vector3.FORWARD, _player)
	assert_eq(_player.view.current, "axe")
	await wait_seconds(0.6)
	assert_eq(_player.view.current, "idle")


func test_a_hit_flinches_and_death_stays_down() -> void:
	_player.health.take_damage(10.0)
	assert_eq(_player.view.current, "hit")
	_player.health.take_damage(1000.0)
	assert_eq(_player.view.current, "death")
	await wait_seconds(1.2)
	assert_eq(_player.view.current, "death", "the dead do not get up")
	var skeleton: Skeleton3D = _player.view.character.skeleton
	assert_lt(skeleton.get_bone_global_pose(skeleton.find_bone("chest")).origin.y, 0.6, "the body lies on the ground")


func test_the_axe_is_in_the_right_hand_and_moves_with_it() -> void:
	var view: PlayerView = _player.view
	assert_eq(view.axe.get_parent(), view.character.skeleton.get_node("RightHand"), "the hand holds it")
	await wait_physics_frames(3)
	var resting: Vector3 = view.axe.global_position
	_player.combat.melee.swing(Vector3.FORWARD, _player)
	await wait_seconds(0.15)
	assert_gt(view.axe.global_position.distance_to(resting), 0.2, "the swing carries the axe")
