class_name TouchControls
extends CanvasLayer
## On-screen controls for phones: a joystick on the left, the buttons on the right
## (AXE and HEAL; FIRE and LOAD as well when the pistol is switched on).
##
## The joystick appears where the thumb lands (dynamic mode). Every control presses
## the same input actions as the keyboard and gamepad, so the game code never knows
## which one was used.

## Show the controls even without a touch screen (for testing on a computer).
@export var always_show: bool = false
## Show the pistol's buttons (FIRE and LOAD). Off while the player has only the axe.
@export var pistol_buttons: bool = false
@export_range(60.0, 400.0, 1.0, "suffix:px") var joystick_size: float = 200.0
@export_range(40.0, 300.0, 1.0, "suffix:px") var fire_button_size: float = 170.0
@export_range(40.0, 300.0, 1.0, "suffix:px") var small_button_size: float = 110.0
## Gap between the buttons and the screen edge, in base-screen pixels.
@export_range(0.0, 200.0, 1.0, "suffix:px") var margin: float = 48.0
@export_range(0.0, 1.0, 0.05) var opacity: float = 0.45
@export var button_colour: Color = Color.WHITE

var _joystick: VirtualJoystick
var _buttons: Dictionary[StringName, TouchScreenButton] = {}


func _ready() -> void:
	visible = always_show or wants_touch_controls()
	_build_joystick()
	if pistol_buttons:
		_add_button(&"fire", tr("FIRE"), fire_button_size)
		_add_button(&"melee", tr("AXE"), small_button_size)
		_add_button(&"reload", tr("LOAD"), small_button_size)
	else:
		_add_button(&"melee", tr("AXE"), fire_button_size)
	_add_button(&"heal", tr("HEAL"), small_button_size)
	get_viewport().size_changed.connect(_place_controls)
	_place_controls()


## True on phones and tablets, in an app or in a browser.
static func wants_touch_controls() -> bool:
	return (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)


func button_for(action: StringName) -> TouchScreenButton:
	return _buttons.get(action)


func joystick() -> VirtualJoystick:
	return _joystick


func _build_joystick() -> void:
	_joystick = VirtualJoystick.new()
	_joystick.name = "Joystick"
	_joystick.joystick_mode = VirtualJoystick.JOYSTICK_DYNAMIC
	_joystick.visibility_mode = VirtualJoystick.VISIBILITY_WHEN_TOUCHED
	_joystick.joystick_size = joystick_size
	_joystick.tip_size = joystick_size / 2.0
	_joystick.action_left = &"move_left"
	_joystick.action_right = &"move_right"
	_joystick.action_up = &"move_up"
	_joystick.action_down = &"move_down"
	_joystick.modulate.a = opacity
	add_child(_joystick)


func _add_button(action: StringName, text: String, size: float) -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = size / 2.0
	var button: TouchScreenButton = TouchScreenButton.new()
	button.name = String(action).capitalize()
	button.action = action
	button.shape = shape
	button.shape_centered = true
	button.texture_normal = _disc(int(size))
	button.modulate = Color(button_colour, opacity)
	button.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	var label: Label = Label.new()
	label.text = text
	label.size = Vector2(size, size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", int(size * 0.24))
	label.add_theme_color_override(&"font_color", Color.BLACK)
	button.add_child(label)
	add_child(button)
	_buttons[action] = button


## A plain filled circle, drawn by code (no image file).
func _disc(size: int) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.93, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var disc: GradientTexture2D = GradientTexture2D.new()
	disc.gradient = gradient
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	disc.width = size
	disc.height = size
	return disc


## The joystick gets the left half of the screen; the buttons sit bottom right.
func _place_controls() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_joystick.position = Vector2.ZERO
	_joystick.size = Vector2(screen.x * 0.5, screen.y)
	var fire: Vector2 = screen - Vector2(margin + fire_button_size, margin + fire_button_size)
	var step: float = small_button_size + margin * 0.5
	if pistol_buttons:
		_buttons[&"fire"].position = fire
		_buttons[&"melee"].position = fire + Vector2(-step, fire_button_size - small_button_size)
		_buttons[&"reload"].position = fire + Vector2(fire_button_size - small_button_size, -step)
	else:
		_buttons[&"melee"].position = fire
	_buttons[&"heal"].position = fire + Vector2(-step, -step)
