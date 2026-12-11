extends Node
## Registers the game's input actions when the game starts (autoload "InputSetup").
##
## The actions are built here in code, not in project.godot, so the list can be
## read and tested in one place. Touch controls press the same actions.

## Stick movement below this share of full tilt is ignored.
const STICK_DEADZONE: float = 0.2

const MOVE_ACTIONS: PackedStringArray = ["move_left", "move_right", "move_up", "move_down"]
const AIM_ACTIONS: PackedStringArray = ["aim_left", "aim_right", "aim_up", "aim_down"]
const BUTTON_ACTIONS: PackedStringArray = ["fire", "melee", "reload", "heal", "pause"]


func _enter_tree() -> void:
	register_actions()


## Adds every action with its keyboard, mouse and gamepad inputs. Safe to call twice.
static func register_actions() -> void:
	_stick("move_left", JOY_AXIS_LEFT_X, -1.0, [KEY_A, KEY_LEFT])
	_stick("move_right", JOY_AXIS_LEFT_X, 1.0, [KEY_D, KEY_RIGHT])
	_stick("move_up", JOY_AXIS_LEFT_Y, -1.0, [KEY_W, KEY_UP])
	_stick("move_down", JOY_AXIS_LEFT_Y, 1.0, [KEY_S, KEY_DOWN])
	_stick("aim_left", JOY_AXIS_RIGHT_X, -1.0, [])
	_stick("aim_right", JOY_AXIS_RIGHT_X, 1.0, [])
	_stick("aim_up", JOY_AXIS_RIGHT_Y, -1.0, [])
	_stick("aim_down", JOY_AXIS_RIGHT_Y, 1.0, [])
	_button("fire", [KEY_SPACE], MOUSE_BUTTON_LEFT, JOY_BUTTON_RIGHT_SHOULDER)
	_button("melee", [KEY_F], MOUSE_BUTTON_RIGHT, JOY_BUTTON_B)
	_button("reload", [KEY_R], MOUSE_BUTTON_NONE, JOY_BUTTON_X)
	_button("heal", [KEY_Q], MOUSE_BUTTON_NONE, JOY_BUTTON_Y)
	_button("pause", [KEY_ESCAPE], MOUSE_BUTTON_NONE, JOY_BUTTON_START)


static func _fresh_action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, STICK_DEADZONE)


static func _add_keys(action: StringName, keys: Array[Key]) -> void:
	for key: Key in keys:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


static func _stick(action: StringName, axis: JoyAxis, direction: float, keys: Array[Key]) -> void:
	_fresh_action(action)
	_add_keys(action, keys)
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = direction
	InputMap.action_add_event(action, motion)


static func _button(action: StringName, keys: Array[Key], mouse: MouseButton, pad: JoyButton) -> void:
	_fresh_action(action)
	_add_keys(action, keys)
	if mouse != MOUSE_BUTTON_NONE:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = mouse
		InputMap.action_add_event(action, click)
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.button_index = pad
	InputMap.action_add_event(action, press)
