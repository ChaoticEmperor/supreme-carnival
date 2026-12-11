extends GutTest
## Tests for pose tables and the rigid-part rig (scripts/anim/), and for the
## zombie model and its two clips.

const ZOMBIE: PackedScene = preload("res://assets/models/chr_zombie_base.glb")
const SHAMBLE: String = "res://assets/anim/zombie_shamble_loop.json"
const ATTACK: String = "res://assets/anim/zombie_attack.json"

var _rig: PartRig


func before_all() -> void:
	_rig = PartRig.from_model(ZOMBIE)


func _clip(keys: Array, looped: bool = false) -> PoseClip:
	return PoseClip.from_table({"length": 1.0, "loop": looped, "keys": keys})


func test_a_clip_eases_between_its_key_poses() -> void:
	var clip: PoseClip = _clip([{"t": 0.0, "rot": {"head": [0, 0, 0]}}, {"t": 1.0, "rot": {"head": [0, 90, 0]}}])
	assert_almost_eq(rad_to_deg(clip.turn_at("head", 0.5).get_euler().y), 45.0, 0.1, "half way at half time")
	assert_lt(rad_to_deg(clip.turn_at("head", 0.1).get_euler().y), 9.0, "slow start (eased), not a straight line")
	assert_almost_eq(rad_to_deg(clip.turn_at("head", 5.0).get_euler().y), 90.0, 0.1, "holds the last pose after the end")
	assert_eq(clip.turn_at("chest", 0.5), Quaternion.IDENTITY, "a bone the clip does not name stays at rest")


func test_a_looping_clip_returns_to_its_first_pose() -> void:
	var clip: PoseClip = _clip([{"t": 0.0, "pos": {"hips": [0, 0, 0]}}, {"t": 0.5, "pos": {"hips": [0, 0.2, 0]}}], true)
	assert_almost_eq(clip.shift_at("hips", 0.5).y, 0.2, 0.001)
	assert_almost_eq(clip.shift_at("hips", 1.0).y, 0.0, 0.001, "back at the start")
	assert_almost_eq(clip.shift_at("hips", 1.5).y, 0.2, 0.001, "and round again")


func test_the_zombie_has_eleven_bones_with_parents_first() -> void:
	assert_eq(_rig.bones.size(), 11)
	for index: int in _rig.bones.size():
		assert_lt(_rig.parents[index], index, "%s comes after the bone it hangs from" % _rig.bones[index])
		assert_not_null(_rig.meshes[index])
	assert_eq(_rig.parents[_rig.bones.find("hips")], -1)
	assert_eq(_rig.bones[_rig.parents[_rig.bones.find("left_lower_arm")]], "left_upper_arm")


func test_joints_are_where_the_spec_puts_them() -> void:
	assert_almost_eq(_rig.joints[_rig.bones.find("hips")].y, 0.92, 0.01)
	assert_almost_eq(_rig.joints[_rig.bones.find("head")].y, 1.50, 0.01, "the neck")
	assert_gt(_rig.joints[_rig.bones.find("left_upper_arm")].x, 0.2, "the character's left is +X")
	assert_lt(_rig.joints[_rig.bones.find("right_upper_arm")].x, -0.2)


func test_a_child_part_follows_its_parent() -> void:
	var clip: PoseClip = _clip([{"t": 0.0, "rot": {"left_upper_arm": [-90, 0, 0]}}])
	var places: Array[Transform3D] = _rig.pose(clip, 0.0)
	var elbow: Vector3 = places[_rig.bones.find("left_lower_arm")].origin
	var shoulder: Vector3 = _rig.joints[_rig.bones.find("left_upper_arm")]
	assert_almost_eq(elbow.y, shoulder.y, 0.01, "the arm is level")
	assert_gt(elbow.z, shoulder.z + 0.25, "and points forward (+Z): a negative X turn swings a limb forward")


func test_the_shamble_loops_and_moves_the_legs() -> void:
	var clip: PoseClip = PoseClip.load_file(SHAMBLE)
	assert_true(clip.loop, "its name ends in loop, so it loops")
	var frames: Array[Array] = _rig.bake(clip, 24)
	assert_eq(frames.size(), 24)
	var leg: int = _rig.bones.find("left_upper_leg")
	assert_false((frames[0][leg] as Transform3D).is_equal_approx(frames[12][leg] as Transform3D), "the leg swings")
	var wrapped: Array[Transform3D] = _rig.pose(clip, clip.length)
	assert_true(wrapped[leg].is_equal_approx(frames[0][leg] as Transform3D), "the end joins the start")
	for bone: String in clip.bones():
		assert_true(_rig.bones.has(bone), "the clip's bone %s exists in the model" % bone)


func test_the_attack_plays_once_and_raises_the_arms() -> void:
	var clip: PoseClip = PoseClip.load_file(ATTACK)
	assert_false(clip.loop)
	var arm: int = _rig.bones.find("left_lower_arm")
	var rest: float = _rig.pose(clip, 0.0)[arm].origin.y
	var raised: float = _rig.pose(clip, 0.25)[arm].origin.y
	assert_gt(raised, rest + 0.15, "the elbow goes up for the strike")
	for bone: String in clip.bones():
		assert_true(_rig.bones.has(bone), "the clip's bone %s exists in the model" % bone)
