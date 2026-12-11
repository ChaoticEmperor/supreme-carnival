extends GutTest
## Tests for scripts/combat/aim_assist.gd: who gets aimed at.

const FORWARD: Vector3 = Vector3(0.0, 0.0, -1.0)


func _pick(targets: Array[Vector3]) -> int:
	return AimAssist.pick_target(Vector3.ZERO, FORWARD, targets, 30.0, 15.0)


func test_picks_the_target_straight_ahead() -> void:
	assert_eq(_pick([Vector3(0.0, 0.0, -5.0)]), 0)


func test_nothing_to_pick_gives_minus_one() -> void:
	assert_eq(_pick([]), -1)


func test_ignores_targets_outside_the_cone() -> void:
	# 30 degree cone means 15 degrees to each side.
	assert_eq(_pick([Vector3(5.0, 0.0, -5.0)]), -1, "45 degrees off is outside")
	assert_eq(_pick([Vector3(1.0, 0.0, -5.0)]), 0, "about 11 degrees off is inside")
	assert_eq(_pick([Vector3(0.0, 0.0, 5.0)]), -1, "behind is outside")


func test_ignores_targets_beyond_the_range() -> void:
	assert_eq(_pick([Vector3(0.0, 0.0, -15.5)]), -1)
	assert_eq(_pick([Vector3(0.0, 0.0, -14.5)]), 0)


func test_picks_the_nearest_of_several() -> void:
	assert_eq(_pick([Vector3(0.0, 0.0, -12.0), Vector3(0.5, 0.0, -4.0), Vector3(0.0, 0.0, -8.0)]), 1)


func test_height_does_not_matter() -> void:
	assert_eq(_pick([Vector3(0.0, 3.0, -5.0)]), 0)


func test_melee_arc() -> void:
	assert_true(AimAssist.in_arc(Vector3.ZERO, FORWARD, Vector3(1.0, 0.0, -1.0), 120.0, 2.0), "45 degrees off")
	assert_false(AimAssist.in_arc(Vector3.ZERO, FORWARD, Vector3(0.0, 0.0, 1.0), 120.0, 2.0), "behind")
	assert_false(AimAssist.in_arc(Vector3.ZERO, FORWARD, Vector3(0.0, 0.0, -3.0), 120.0, 2.0), "too far")
