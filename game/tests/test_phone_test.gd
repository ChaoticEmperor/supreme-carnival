extends GutTest
## Tests for the Phase 0.3 phone test scene: an empty 3D scene with a
## frame-rate label (scenes/maps/phone_test.tscn).

const SCENE_PATH: String = "res://scenes/maps/phone_test.tscn"
const PhoneTest: GDScript = preload("res://scripts/maps/phone_test.gd")
const FAST_UPDATE_INTERVAL: float = 0.05
const MAX_WAIT_SECONDS: float = 3.0

var _scene: Node3D


func before_each() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	_scene = packed.instantiate() as Node3D
	_scene.set("update_interval", FAST_UPDATE_INTERVAL)


func after_each() -> void:
	if is_instance_valid(_scene) and not _scene.is_inside_tree():
		_scene.free()


func test_scene_loads_and_instantiates() -> void:
	assert_true(ResourceLoader.exists(SCENE_PATH), "the scene file exists")
	assert_not_null(_scene, "the scene makes a Node3D")
	assert_eq(_scene.get_script(), PhoneTest, "the root node runs phone_test.gd")


func test_scene_file_stays_tiny() -> void:
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_eq(packed.get_state().get_node_count(), 1,
			"the scene file holds only the root node; the rest is built in code")


func test_creates_a_current_camera() -> void:
	add_child_autofree(_scene)
	var camera: Camera3D = _scene.get_node_or_null("Camera") as Camera3D
	assert_not_null(camera, "a Camera3D called Camera exists")
	assert_same(_scene.get_viewport().get_camera_3d(), camera, "it is the active camera")


func test_creates_an_fps_label_on_a_canvas_layer() -> void:
	add_child_autofree(_scene)
	var hud: CanvasLayer = _scene.get_node_or_null("Hud") as CanvasLayer
	assert_not_null(hud, "a CanvasLayer called Hud exists")
	var label: Label = _scene.get_node_or_null("Hud/FpsLabel") as Label
	assert_not_null(label, "a Label called FpsLabel exists on the Hud")
	assert_ne(label.text, "", "the label shows placeholder text straight away")
	assert_false(_has_digit(_first_line(label)),
			"no number is shown before the first measurement")


func test_label_shows_a_number_after_some_frames() -> void:
	add_child_autofree(_scene)
	var label: Label = _scene.get_node("Hud/FpsLabel") as Label
	var first_text: String = label.text
	await wait_until(func() -> bool: return _has_digit(_first_line(label)), MAX_WAIT_SECONDS)
	assert_ne(label.text, first_text, "the label text changed")
	assert_true(_has_digit(_first_line(label)),
			"the label now contains a number: '%s'" % label.text)
	assert_string_contains(_first_line(label), "FPS")
	assert_string_contains(_first_line(label), "ms")


func test_exported_settings_reach_the_label() -> void:
	_scene.set("font_size", 72)
	_scene.set("margin", 100)
	add_child_autofree(_scene)
	var label: Label = _scene.get_node("Hud/FpsLabel") as Label
	assert_eq(label.get_theme_font_size("font_size"), 72, "font size comes from the export")
	assert_gt(label.position.x, 99.0, "left margin comes from the export")
	assert_gt(label.position.y, 99.0, "top margin comes from the export")


func test_default_label_is_big_enough_for_a_phone() -> void:
	add_child_autofree(_scene)
	var label: Label = _scene.get_node("Hud/FpsLabel") as Label
	var base_height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var share: float = float(label.get_theme_font_size("font_size")) / float(base_height)
	assert_gt(share, 0.05, "text is taller than 5% of the screen height")


func test_label_is_placed_again_when_the_window_size_changes() -> void:
	add_child_autofree(_scene)
	var label: Label = _scene.get_node("Hud/FpsLabel") as Label
	_scene.set("margin", 100)
	_scene.get_viewport().size_changed.emit()
	assert_gt(label.position.x, 99.0, "the new margin is used after a resize")


func test_no_error_when_the_window_changes_while_outside_the_tree() -> void:
	add_child(_scene)
	var label: Label = _scene.get_node("Hud/FpsLabel") as Label
	var position_before: Vector2 = label.position
	_scene.set("margin", 100)
	remove_child(_scene)
	get_viewport().size_changed.emit()
	assert_eq(label.position, position_before, "nothing moves and no script error is printed")


func test_camera_uses_the_exported_pose() -> void:
	assert_almost_eq(float(_scene.get("camera_pitch_degrees")), -55.0, 0.01,
			"the plan's 55 degree top-down view is the default")
	_scene.set("camera_pitch_degrees", -30.0)
	_scene.set("camera_position", Vector3(1.0, 2.0, 3.0))
	add_child_autofree(_scene)
	var camera: Camera3D = _scene.get_node("Camera") as Camera3D
	assert_almost_eq(camera.rotation_degrees.x, -30.0, 0.01, "pitch comes from the export")
	assert_eq(camera.position, Vector3(1.0, 2.0, 3.0), "position comes from the export")


func _first_line(label: Label) -> String:
	return label.text.get_slice("\n", 0)


func _has_digit(text: String) -> bool:
	var regex: RegEx = RegEx.create_from_string("[0-9]")
	return regex.search(text) != null
