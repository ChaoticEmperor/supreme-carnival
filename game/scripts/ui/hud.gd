class_name Hud
extends CanvasLayer
## Prototype heads-up display: health, ammunition and one big message line.
## Others call the three set/show functions; the display knows nothing about the game.

@export_range(12, 120, 1, "suffix:px") var font_size: int = 36
@export_range(12, 240, 1, "suffix:px") var message_font_size: int = 84
@export_range(0, 200, 1, "suffix:px") var margin: int = 28
@export_range(0, 32, 1, "suffix:px") var outline_size: int = 8

var _health: Label
var _ammo: Label
var _message: Label
var _build: Label


func _ready() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.position = Vector2(margin, margin)
	add_child(column)
	_health = _label(font_size)
	_ammo = _label(font_size)
	column.add_child(_health)
	column.add_child(_ammo)
	_message = _label(message_font_size)
	_message.set_anchors_preset(Control.PRESET_FULL_RECT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_message)
	_build = _label(font_size / 2)
	_build.text = BuildInfo.LABEL
	_build.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, margin / 2)
	_build.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_build)
	set_health(0.0, 0.0)
	set_ammo(0, 0, false)


func set_health(health: float, max_health: float) -> void:
	_health.text = tr("HEALTH %d / %d") % [ceili(health), ceili(max_health)]


func set_ammo(rounds: int, reserve: int, reloading: bool) -> void:
	if reloading:
		_ammo.text = tr("RELOADING…  (%d spare)") % reserve
	else:
		_ammo.text = tr("AMMO %d / %d") % [rounds, reserve]


## Shows a big line in the middle of the screen. An empty text hides it.
func show_message(text: String) -> void:
	_message.text = text


func health_text() -> String:
	return _health.text


func ammo_text() -> String:
	return _ammo.text


func message_text() -> String:
	return _message.text


func build_text() -> String:
	return _build.text


func _label(size: int) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", Color.WHITE)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", outline_size)
	return label
