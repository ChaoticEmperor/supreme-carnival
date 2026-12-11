extends GutTest
## Tests for the on-screen controls (scripts/ui/touch_controls.gd).

var _controls: TouchControls


func before_each() -> void:
	_controls = TouchControls.new()
	_controls.always_show = true
	_controls.pistol_buttons = true
	add_child_autofree(_controls)


func test_shown_when_forced() -> void:
	assert_true(_controls.visible)


func test_joystick_appears_under_the_thumb_and_moves_the_player() -> void:
	var joystick: VirtualJoystick = _controls.joystick()
	assert_eq(joystick.joystick_mode, VirtualJoystick.JOYSTICK_DYNAMIC, "dynamic mode")
	assert_eq(joystick.action_left, &"move_left")
	assert_eq(joystick.action_right, &"move_right")
	assert_eq(joystick.action_up, &"move_up")
	assert_eq(joystick.action_down, &"move_down")


func test_joystick_owns_the_left_half_of_the_screen() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var joystick: VirtualJoystick = _controls.joystick()
	assert_almost_eq(joystick.size.x, screen.x / 2.0, 1.0)
	assert_almost_eq(joystick.size.y, screen.y, 1.0)


func test_four_buttons_press_their_actions() -> void:
	for action: StringName in [&"fire", &"melee", &"reload", &"heal"]:
		var button: TouchScreenButton = _controls.button_for(action)
		assert_not_null(button, "a %s button exists" % action)
		assert_eq(button.action, String(action))
		assert_true(InputMap.has_action(action), "its action is registered")


func test_buttons_sit_on_the_right_and_inside_the_screen() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	for action: StringName in [&"fire", &"melee", &"reload", &"heal"]:
		var button: TouchScreenButton = _controls.button_for(action)
		var size: Vector2 = button.texture_normal.get_size()
		assert_gt(button.position.x, screen.x / 2.0, "%s is on the right half" % action)
		assert_gte(button.position.y, 0.0, "%s is below the top edge" % action)
		assert_lte(button.position.x + size.x, screen.x, "%s is left of the right edge" % action)
		assert_lte(button.position.y + size.y, screen.y, "%s is above the bottom edge" % action)


func test_buttons_do_not_overlap() -> void:
	var actions: Array[StringName] = [&"fire", &"melee", &"reload", &"heal"]
	for i: int in actions.size():
		for j: int in range(i + 1, actions.size()):
			var a: TouchScreenButton = _controls.button_for(actions[i])
			var b: TouchScreenButton = _controls.button_for(actions[j])
			var gap: float = (a.position + a.texture_normal.get_size() / 2.0).distance_to(
				b.position + b.texture_normal.get_size() / 2.0
			)
			var needed: float = (a.texture_normal.get_size().x + b.texture_normal.get_size().x) / 2.0
			assert_gte(gap, needed, "%s and %s do not overlap" % [actions[i], actions[j]])


func test_axe_only_layout_has_two_buttons() -> void:
	var axe_only: TouchControls = TouchControls.new()
	axe_only.always_show = true
	add_child_autofree(axe_only)
	assert_null(axe_only.button_for(&"fire"), "no FIRE button without the pistol")
	assert_null(axe_only.button_for(&"reload"), "no LOAD button either")
	var axe: TouchScreenButton = axe_only.button_for(&"melee")
	assert_eq(axe.texture_normal.get_size().x, axe_only.fire_button_size, "the axe gets the big button")
	assert_not_null(axe_only.button_for(&"heal"))
