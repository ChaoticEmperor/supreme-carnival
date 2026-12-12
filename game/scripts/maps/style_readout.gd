class_name StyleReadout
extends CanvasLayer
## The corner readout of the style scenes: the scene's title, the build, frames per second
## and draw calls, and a button back to the game. For looking at a style scene on a phone.

const GAME_SCENE: String = "res://scenes/maps/village.tscn"

@export var title: String = ""
@export_range(10, 60, 1) var font_size: int = 30

var _numbers: Label
var _frames: int = 0
var _since: float = 0.0


func _ready() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(column)
	_numbers = Label.new()
	_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_numbers.add_theme_font_size_override(&"font_size", font_size)
	_numbers.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_numbers.add_theme_constant_override(&"outline_size", 8)
	column.add_child(_numbers)
	var back: Button = Button.new()
	back.text = tr("BACK TO GAME")
	back.add_theme_font_size_override(&"font_size", font_size)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))
	column.add_child(back)


func _process(delta: float) -> void:
	_frames += 1
	_since += delta
	if _since < 0.5:
		return
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_numbers.text = "%s  %s\n%s" % [title, BuildInfo.LABEL, tr("FPS %d   DRAWS %d") % [roundi(float(_frames) / _since), draws]]
	_frames = 0
	_since = 0.0
