class_name DebugReadout
extends CanvasLayer
## Debug numbers at the top right: frames per second, time per frame, zombies
## alive and draw calls, with a button that switches the soak test on and off and
## one that steps through the ways the horde is drawn (HordeViews.Mode).

## The standalone scene that shows the look the game is to have (docs/STYLE_BIBLE.md).
const STYLE_SCENE: String = "res://scenes/style_target.tscn"
const ISLAND_SCENE: String = "res://scenes/island_study.tscn"

signal soak_toggled(on: bool)
signal models_toggled(mode: int)

@export_range(0.05, 2.0, 0.05, "suffix:s") var update_interval: float = 0.5
@export_range(12, 120, 1, "suffix:px") var font_size: int = 30
@export_range(0, 200, 1, "suffix:px") var margin: int = 28

var zombies_alive: int = 0
var soak_on: bool = false
var models_mode: int = HordeViews.Mode.MODULAR

var _label: Label
var _button: Button
var _models_button: Button
var _frames: int = 0
var _window_start_usec: int = 0


func _ready() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, margin)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(column)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.add_theme_font_size_override(&"font_size", font_size)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 8)
	column.add_child(_label)
	_button = Button.new()
	_button.add_theme_font_size_override(&"font_size", font_size)
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(func() -> void: set_soak(not soak_on))
	column.add_child(_button)
	_models_button = Button.new()
	_models_button.add_theme_font_size_override(&"font_size", font_size)
	_models_button.focus_mode = Control.FOCUS_NONE
	_models_button.pressed.connect(func() -> void: set_models((models_mode + 1) % HordeViews.Mode.size()))
	column.add_child(_models_button)
	for entry: Array in [[tr("STYLE TARGET"), STYLE_SCENE], [tr("ISLAND STUDY"), ISLAND_SCENE]]:
		var style: Button = Button.new()
		style.text = entry[0]
		style.add_theme_font_size_override(&"font_size", font_size)
		style.focus_mode = Control.FOCUS_NONE
		style.pressed.connect(get_tree().change_scene_to_file.bind(entry[1]))
		column.add_child(style)
	_window_start_usec = Time.get_ticks_usec()
	_show_button()
	show_numbers(0.0, 0.0)


func _process(_delta: float) -> void:
	_frames += 1
	var elapsed_usec: int = Time.get_ticks_usec() - _window_start_usec
	if float(elapsed_usec) < update_interval * 1000000.0:
		return
	var seconds: float = float(elapsed_usec) / 1000000.0
	show_numbers(float(_frames) / seconds, 1000.0 * seconds / float(_frames))
	_window_start_usec = Time.get_ticks_usec()
	_frames = 0


func show_numbers(fps: float, frame_ms: float) -> void:
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_label.text = tr("FPS %d  (%.1f ms)\nZOMBIES %d   DRAWS %d") % [roundi(fps), frame_ms, zombies_alive, draws]


func set_soak(on: bool) -> void:
	soak_on = on
	_show_button()
	soak_toggled.emit(on)


func set_models(mode: int) -> void:
	models_mode = mode
	_show_button()
	models_toggled.emit(mode)


func text() -> String:
	return _label.text


func button_text() -> String:
	return _button.text


func _show_button() -> void:
	_button.text = tr("SOAK TEST: ON") if soak_on else tr("SOAK TEST: OFF")
	_models_button.text = [tr("ZOMBIES: BOX"), tr("ZOMBIES: MODULAR"), tr("ZOMBIES: SKELETONS")][models_mode]
