extends GutTest
## Tests for the input actions registered by autoload/input_setup.gd.

const InputSetupScript: GDScript = preload("res://autoload/input_setup.gd")
const ALL_ACTIONS: PackedStringArray = [
	"move_left", "move_right", "move_up", "move_down",
	"aim_left", "aim_right", "aim_up", "aim_down",
	"fire", "melee", "reload", "heal", "pause",
]


func test_every_action_exists() -> void:
	for action: String in ALL_ACTIONS:
		assert_true(InputMap.has_action(action), "action %s is registered" % action)


func test_every_action_works_on_a_gamepad() -> void:
	for action: String in ALL_ACTIONS:
		var found: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				found = true
		assert_true(found, "action %s has a gamepad input" % action)


func test_move_and_buttons_work_on_a_keyboard() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "fire", "melee", "reload", "heal", "pause"]:
		var found: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				found = true
		assert_true(found, "action %s has a key" % action)


func test_fire_works_with_the_mouse() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(click.is_action("fire"), "left click fires")


func test_registering_twice_adds_nothing() -> void:
	var before: int = InputMap.action_get_events("fire").size()
	InputSetupScript.call("register_actions")
	assert_eq(InputMap.action_get_events("fire").size(), before, "no doubled inputs")


func test_w_key_means_up() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	assert_true(key.is_action("move_up"))
	assert_false(key.is_action("move_down"))
