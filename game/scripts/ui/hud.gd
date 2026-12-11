class_name Hud
extends CanvasLayer
## Prototype heads-up display: the clock, health, ammunition, medkits and notes,
## and one big message line.
## Others call the three set/show functions; the display knows nothing about the game.

@export_range(12, 120, 1, "suffix:px") var font_size: int = 36
@export_range(12, 240, 1, "suffix:px") var message_font_size: int = 84
@export_range(0, 200, 1, "suffix:px") var margin: int = 28
@export_range(0, 32, 1, "suffix:px") var outline_size: int = 8

var _health: Label
var _ammo: Label
var _items: Label
var _clock: Label
var _message: Label
var _build: Label


func _ready() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.position = Vector2(margin, margin)
	add_child(column)
	_health = _label(font_size)
	_ammo = _label(font_size)
	_items = _label(font_size)
	_clock = _label(font_size)
	column.add_child(_clock)
	column.add_child(_health)
	column.add_child(_ammo)
	column.add_child(_items)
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
	_ammo.visible = true
	if reloading:
		_ammo.text = tr("RELOADING…  (%d spare)") % reserve
	else:
		_ammo.text = tr("AMMO %d / %d") % [rounds, reserve]


## Hides the ammunition line (while the player has no gun).
func hide_ammo() -> void:
	_ammo.visible = false


func set_items(medkits: int, notes: int) -> void:
	_items.text = tr("MEDKITS %d   NOTES %d") % [medkits, notes]


## Shows the phase, the day and the time left, such as "DAY 1  2:41".
func set_clock(phase: int, day: int, seconds_left: float) -> void:
	var seconds: int = ceili(maxf(seconds_left, 0.0))
	var time: String = "%d:%02d" % [seconds / 60, seconds % 60]
	match phase:
		GameState.Phase.DAY:
			_clock.text = tr("DAY %d  %s") % [day, time]
		GameState.Phase.DUSK:
			_clock.text = tr("DUSK  %s") % time
		GameState.Phase.NIGHT:
			_clock.text = tr("NIGHT %d  %s") % [day, time]
		GameState.Phase.DAWN:
			_clock.text = tr("DAWN")
		_:
			_clock.text = ""


## Shows a big line in the middle of the screen. An empty text hides it.
func show_message(text: String) -> void:
	_message.text = text


func health_text() -> String:
	return _health.text


func ammo_text() -> String:
	return _ammo.text if _ammo.visible else ""


func items_text() -> String:
	return _items.text


func clock_text() -> String:
	return _clock.text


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
