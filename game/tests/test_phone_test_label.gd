extends GutTest
## Tests for what the phone test label says: the frame-rate numbers, the
## renderer line, translation, and the safe-area maths (scripts/maps/phone_test.gd).

const SCENE_PATH: String = "res://scenes/maps/phone_test.tscn"
const PhoneTest: GDScript = preload("res://scripts/maps/phone_test.gd")
const ONE_SECOND_USEC: int = 1000000
const MAX_WAIT_MSEC: int = 3000

var _scene: Node3D


func before_each() -> void:
	_scene = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D


func after_each() -> void:
	if is_instance_valid(_scene) and not _scene.is_inside_tree():
		_scene.free()


func test_frame_numbers_for_known_frame_rates() -> void:
	assert_eq(PhoneTest.frame_numbers(30, ONE_SECOND_USEC), Vector2(30.0, 1000.0 / 30.0))
	assert_eq(PhoneTest.frame_numbers(15, ONE_SECOND_USEC / 4), Vector2(60.0, 1000.0 / 60.0))
	assert_eq(PhoneTest.frame_numbers(5, ONE_SECOND_USEC), Vector2(5.0, 200.0),
			"a slow phone is measured correctly too")


func test_frame_numbers_are_zero_when_nothing_was_measured() -> void:
	assert_eq(PhoneTest.frame_numbers(0, ONE_SECOND_USEC), Vector2.ZERO)
	assert_eq(PhoneTest.frame_numbers(10, 0), Vector2.ZERO)


func test_label_shows_the_measured_numbers() -> void:
	add_child_autofree(_scene)
	_scene.set_process(false)
	_scene.call("show_measurement", 50, ONE_SECOND_USEC)
	assert_eq(_line(0), "FPS: 50  (20.0 ms)")
	_scene.call("show_measurement", 5, ONE_SECOND_USEC)
	assert_eq(_line(0), "FPS: 5  (200.0 ms)")


func test_label_names_the_renderer_that_is_running() -> void:
	add_child_autofree(_scene)
	_scene.set_process(false)
	var expected: String = "Renderer: %s (%s)" % [
			RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name()]
	assert_eq(_line(1), expected, "shown before the first measurement")
	_scene.call("show_measurement", 50, ONE_SECOND_USEC)
	assert_eq(_line(1), expected, "and still shown after it")


func test_label_is_measured_with_the_real_clock() -> void:
	# With game time stopped, a label that counted game time would never update.
	var old_time_scale: float = Engine.time_scale
	Engine.time_scale = 0.0
	_scene.set("update_interval", 0.05)
	add_child_autofree(_scene)
	var deadline_msec: int = Time.get_ticks_msec() + MAX_WAIT_MSEC
	while _line(0) == "FPS: --" and Time.get_ticks_msec() < deadline_msec:
		await get_tree().process_frame
	Engine.time_scale = old_time_scale
	assert_ne(_line(0), "FPS: --", "the label updates while game time stands still")


func test_label_text_goes_through_translation() -> void:
	var translation: Translation = Translation.new()
	translation.locale = TranslationServer.get_locale()
	translation.add_message("FPS: --", "ZZ: --")
	translation.add_message("FPS: %d  (%.1f ms)", "ZZ %d / %.1f")
	translation.add_message("Renderer: %s (%s)", "YY %s / %s")
	TranslationServer.add_translation(translation)
	add_child_autofree(_scene)
	_scene.set_process(false)
	var placeholder: String = _line(0)
	_scene.call("show_measurement", 50, ONE_SECOND_USEC)
	var measured: String = _line(0)
	var renderer: String = _line(1)
	TranslationServer.remove_translation(translation)
	assert_eq(placeholder, "ZZ: --", "the placeholder is looked up with tr()")
	assert_eq(measured, "ZZ 50 / 20.0", "the numbers line is looked up with tr()")
	assert_true(renderer.begins_with("YY "), "the renderer line is looked up with tr()")


func test_safe_inset_is_zero_without_a_safe_area() -> void:
	var inset: Vector2 = PhoneTest.safe_inset(
			Rect2i(), Vector2i.ZERO, Vector2.ONE, Vector2(1280.0, 720.0), 0.2)
	assert_eq(inset, Vector2.ZERO)


func test_safe_inset_converts_a_notch_to_base_pixels() -> void:
	# A 120 pixel notch on the left of a 2400 x 1080 phone, drawn at 1.5x scale.
	var inset: Vector2 = PhoneTest.safe_inset(
			Rect2i(120, 0, 2280, 1080), Vector2i.ZERO, Vector2(1.5, 1.5),
			Vector2(1600.0, 720.0), 0.2)
	assert_eq(inset, Vector2(80.0, 0.0))


func test_safe_inset_never_goes_negative_or_too_far() -> void:
	# On a desktop the window sits inside the screen, so the raw value is negative.
	var desktop: Vector2 = PhoneTest.safe_inset(
			Rect2i(0, 30, 1920, 1050), Vector2i(200, 200), Vector2.ONE,
			Vector2(1280.0, 720.0), 0.2)
	assert_eq(desktop, Vector2.ZERO, "a negative value is treated as no inset")
	var absurd: Vector2 = PhoneTest.safe_inset(
			Rect2i(5000, 5000, 10, 10), Vector2i.ZERO, Vector2.ONE,
			Vector2(1280.0, 720.0), 0.2)
	assert_eq(absurd, Vector2(256.0, 144.0), "a wrong value cannot push the label off screen")


func _line(index: int) -> String:
	var label: Label = _scene.get_node("Hud/FpsLabel") as Label
	return label.text.get_slice("\n", index)
