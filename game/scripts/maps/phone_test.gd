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

var _camera: Camera3D
var _fps_label: Label
var _elapsed: float = 0.0
var _frames: int = 0


func _ready() -> void:
	_build_camera()
	_build_label()
	get_viewport().size_changed.connect(_apply_margins)


func _process(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	if _elapsed < update_interval:
		return
	var fps: float = float(_frames) / _elapsed
	var frame_ms: float = 1000.0 * _elapsed / float(_frames)
	_fps_label.text = tr("FPS: %d  (%.1f ms)") % [roundi(fps), frame_ms]
	_elapsed = 0.0
	_frames = 0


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
	_fps_label.text = tr("FPS: --")
	_fps_label.add_theme_font_size_override("font_size", font_size)
	_fps_label.add_theme_color_override("font_color", text_colour)
	_fps_label.add_theme_color_override("font_outline_color", outline_colour)
	_fps_label.add_theme_constant_override("outline_size", outline_size)
	hud.add_child(_fps_label)
	_apply_margins()


func _apply_margins() -> void:
	var viewport: Viewport = get_viewport()
	var inset: Vector2 = safe_inset(
			DisplayServer.get_display_safe_area(), get_window().position,
			viewport.get_stretch_transform().get_scale(),
			viewport.get_visible_rect().size, max_safe_inset_ratio)
	_fps_label.position = inset + Vector2(float(margin), float(margin))
