extends SceneTree
## Draws game models as the island study's camera sees them: from a corner, 45 degrees
## down, without perspective, in the island study's light, at a fixed number of pixels
## per metre. For laying a model beside a crop of a reference picture at the same scale.
##   xvfb-run -a godot --path game --rendering-driver opengl3 --resolution <w>x<h> \
##       -s tools/render_model_iso.gd -- <out.png> <pixels per metre> <model> [turn degrees] [model turn ...]
## Several models are set in a row, left to right on the screen. A model turned 0 degrees
## shows its front (the Sculta -Y side) at the lower left and its +X side at the lower right.

const PITCH: float = 45.0
const BACKGROUND: Color = Color(0.86, 0.80, 0.66)

var _frames: int = 0
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	var stage: StyleStage = StyleStage.new()
	stage.sun_height = 50.0
	stage.sun_turn = 62.0
	stage.sun_energy = 0.62
	stage.ambient_energy = 0.5
	stage.ambient_colour = Color(0.72, 0.78, 0.86)
	stage.shadow_strength = 0.6
	stage.shadow_softness = 3.0
	stage.shadow_distance = 120.0
	stage.bounce_energy = 0.12
	stage.sky_colour = BACKGROUND
	stage.haze_density = 0.0
	root.add_child(stage)
	stage.add_light()
	var ground: PackedVector2Array = PackedVector2Array([Vector2(-60, -60), Vector2(60, -60), Vector2(60, 60), Vector2(-60, 60)])
	stage.add_flat("Ground", ground, 0.0, BACKGROUND)
	var count: int = (args.size() - 1) / 2
	var view_metres: float = float(DisplayServer.window_get_size().y) / args[1].to_float()
	# Screen-right on the ground is (1, 0, -1); models are spaced along it.
	var across: Vector3 = Vector3(1.0, 0.0, -1.0).normalized()
	var spacing: float = float(DisplayServer.window_get_size().x) / args[1].to_float() / float(count)
	for index: int in count:
		var model: Node3D = (load("res://assets/models/%s.glb" % args[2 + index * 2]) as PackedScene).instantiate() as Node3D
		model.rotation_degrees.y = args[3 + index * 2].to_float()
		model.position = across * spacing * (float(index) - float(count - 1) / 2.0)
		stage.add_child(model)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = view_metres
	camera.far = 200.0
	stage.add_child(camera)
	# Look at a point a little above the ground, so tall models sit in the middle.
	var target: Vector3 = Vector3(0.0, view_metres * 0.3, 0.0)
	var from: Vector3 = target + Vector3(0.0, 0.0, 40.0).rotated(Vector3.RIGHT, deg_to_rad(-PITCH)).rotated(Vector3.UP, deg_to_rad(45.0))
	camera.look_at_from_position(from, target, Vector3.UP)
	camera.make_current()
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frames += 1
	if _frames < 8:
		return
	var saved: Error = root.get_texture().get_image().save_png(_out)
	print("model picture %s: %s" % [_out, error_string(saved)])
	quit()
