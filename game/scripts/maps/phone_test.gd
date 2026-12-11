extends Node3D
## Phase 0.3 phone test: an empty 3D scene with a frame-rate label.
##
## The scene file holds only this node. The camera and the label are built
## here in code, so the scene file stays tiny and has no fragile resource IDs.

## Seconds between label updates. The numbers are averaged over this time.
@export_range(0.05, 2.0, 0.05, "suffix:s") var update_interval: float = 0.25
## Label text size, in pixels of the 1280 x 720 base screen.
@export_range(16, 160, 1, "suffix:px") var font_size: int = 48
## Gap between the screen edge and the label, in base-screen pixels.
@export_range(0, 200, 1, "suffix:px") var margin: int = 32
## Dark outline around the text, so it stays readable on any background.
@export_range(0, 32, 1, "suffix:px") var outline_size: int = 10
@export var text_colour: Color = Color.WHITE
@export var outline_colour: Color = Color.BLACK
## Where the camera sits and how far it tilts down (the plan's top-down view).
@export var camera_position: Vector3 = Vector3(0.0, 10.0, 7.0)
@export_range(-90.0, 0.0, 1.0, "degrees") var camera_pitch_degrees: float = -55.0
## Largest share of the screen that a notch or rounded corner may push the
## label inwards. Stops a wrong value from the phone hiding the label.
@export_range(0.0, 0.5, 0.01) var max_safe_inset_ratio: float = 0.2

## One second, in the microseconds that Godot's clock counts.
const USEC_PER_SECOND: float = 1000000.0

var _camera: Camera3D
var _fps_label: Label
var _fps_line: String = ""
var _window_start_usec: int = 0
var _frames: int = 0


func _ready() -> void:
	_build_camera()
	_build_label()
	get_viewport().size_changed.connect(_apply_margins)
	_window_start_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	# Real clock time, not delta: Godot caps delta at 8 physics steps and
	# multiplies it by Engine.time_scale, which would make the number wrong.
	_frames += 1
	var now_usec: int = Time.get_ticks_usec()
	var elapsed_usec: int = now_usec - _window_start_usec
	if float(elapsed_usec) < update_interval * USEC_PER_SECOND:
		return
	show_measurement(_frames, elapsed_usec)
	_window_start_usec = now_usec
	_frames = 0


## Frames per second (x) and milliseconds per frame (y) for a number of
## frames drawn in a stretch of real time. Zero when nothing was measured.
static func frame_numbers(frames: int, elapsed_usec: int) -> Vector2:
	if frames <= 0 or elapsed_usec <= 0:
		return Vector2.ZERO
	var seconds: float = float(elapsed_usec) / USEC_PER_SECOND
	return Vector2(float(frames) / seconds, 1000.0 * seconds / float(frames))


## Writes one measurement on the label.
func show_measurement(frames: int, elapsed_usec: int) -> void:
	var numbers: Vector2 = frame_numbers(frames, elapsed_usec)
	_fps_line = tr("FPS: %d  (%.1f ms)") % [roundi(numbers.x), numbers.y]
	_refresh_label()


## The renderer Godot really started, which can differ from the project
## setting: on a phone without Vulkan it quietly switches to OpenGL.
func renderer_line() -> String:
	return tr("Renderer: %s (%s)") % [
			RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name()]


## Turns the phone's safe area (the part of the screen with no notch or
## rounded corner) into a top-left inset in base-screen pixels.
static func safe_inset(
		safe_area: Rect2i, window_position: Vector2i, stretch_scale: Vector2,
		view_size: Vector2, max_ratio: float) -> Vector2:
	if safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return Vector2.ZERO
	if stretch_scale.x <= 0.0 or stretch_scale.y <= 0.0:
		return Vector2.ZERO
	var inset: Vector2 = Vector2(safe_area.position - window_position) / stretch_scale
	return inset.clamp(Vector2.ZERO, view_size * max_ratio)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.position = camera_position
	_camera.rotation_degrees = Vector3(camera_pitch_degrees, 0.0, 0.0)
	add_child(_camera)
	_camera.make_current()


func _build_label() -> void:
	var hud: CanvasLayer = CanvasLayer.new()
	hud.name = "Hud"
	add_child(hud)

	_fps_label = Label.new()
	_fps_label.name = "FpsLabel"
	_fps_line = tr("FPS: --")
	_refresh_label()
	_fps_label.add_theme_font_size_override("font_size", font_size)
	_fps_label.add_theme_color_override("font_color", text_colour)
	_fps_label.add_theme_color_override("font_outline_color", outline_colour)
	_fps_label.add_theme_constant_override("outline_size", outline_size)
	hud.add_child(_fps_label)
	_apply_margins()


func _refresh_label() -> void:
	_fps_label.text = _fps_line + "\n" + renderer_line()


func _apply_margins() -> void:
	# The window can change size while this scene is outside the tree.
	if not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	var inset: Vector2 = safe_inset(
			DisplayServer.get_display_safe_area(), get_window().position,
			viewport.get_stretch_transform().get_scale(),
			viewport.get_visible_rect().size, max_safe_inset_ratio)
	_fps_label.position = inset + Vector2(float(margin), float(margin))
