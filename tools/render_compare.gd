extends SceneTree
## Draws two rows of models on grass under the game's daylight, seen from the game
## camera's angle: the first row above (further away), the second below it. Used to
## show current models beside trial ones. Run through tools/build_assets.sh:
##   godot --path game -s tools/render_compare.gd -- <out.png> <metres high> <spacing> <model> ... -- <model> ...
## It needs a screen (or a virtual one, xvfb-run).

const MODELS: String = "res://assets/models/%s.glb"
## The game camera looks down at this angle (follow_camera.gd: 19 up, 12.5 back).
const CAMERA_PITCH: float = -56.7

var _frames: int = 0
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	var high: float = args[1].to_float()
	var spacing: float = args[2].to_float()
	process_frame.connect(_on_frame)
	root.size = Vector2i(1600, 1000)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.45, 0.6, 0.75)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.52, 0.5, 0.62)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.72)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	var grass: StandardMaterial3D = StandardMaterial3D.new()
	grass.albedo_color = Color(0.42, 0.5, 0.36)
	grass.roughness = 1.0
	plane.material = grass
	ground.mesh = plane
	root.add_child(ground)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = high
	camera.rotation_degrees = Vector3(CAMERA_PITCH, 0.0, 0.0)
	camera.position = Vector3(0.0, 0.8, 0.0) + camera.basis.z * 60.0
	camera.far = 200.0
	root.add_child(camera)
	var rows: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	var row: int = 0
	for index: int in range(3, args.size()):
		if args[index] == "--":
			row = 1
		else:
			rows[row].append(args[index])
	for line: int in 2:
		for column: int in rows[line].size():
			var model: Node3D = (load(MODELS % rows[line][column]) as PackedScene).instantiate() as Node3D
			# Turned a little, so two walls and the roof are seen.
			model.rotation_degrees.y = 25.0
			model.position = Vector3((float(column) - float(rows[line].size() - 1) / 2.0) * spacing, 0.0, (float(line) - 0.5) * high * 0.52)
			root.add_child(model)


func _on_frame() -> void:
	_frames += 1
	if _frames < 6:
		return
	var saved: Error = root.get_texture().get_image().save_png(_out)
	print("comparison %s: %s" % [_out, error_string(saved)])
	quit()
