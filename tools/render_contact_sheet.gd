extends SceneTree
## Draws a contact sheet for one animation clip of a character: eight moments of
## the clip, seen from the side (top row) and from the front (bottom row), each
## beside a grey block 1.8 metres tall for scale. Run through tools/build_assets.sh:
##   godot --path game -s tools/render_contact_sheet.gd -- <model.glb> <clip.json> <out.png>
## It needs a screen (or a virtual one, xvfb-run), because Godot draws nothing without.

const COLUMNS: int = 8
const SPACING: float = 1.65
const SCALE_FIGURE_HEIGHT: float = 1.8

var _frames: int = 0
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var rig: PartRig = PartRig.from_model(load(args[0]) as PackedScene)
	var clip: PoseClip = PoseClip.load_file(args[1])
	_out = args[2]
	root.size = Vector2i(1600, 640)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.91, 0.92, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.75)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	sun.light_energy = 0.6
	root.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.4
	camera.position = Vector3(0.0, 0.0, 20.0)
	root.add_child(camera)
	for row: int in 2:
		for column: int in COLUMNS:
			var time: float = clip.length * float(column) / float(COLUMNS if clip.loop else COLUMNS - 1)
			var x: float = (float(column) - float(COLUMNS - 1) / 2.0) * SPACING
			var y: float = 0.25 if row == 0 else -2.45
			# Side view: the character walks to the right. Front view: it faces the camera.
			var turn: Basis = Basis(Vector3.UP, PI / 2.0) if row == 0 else Basis.IDENTITY
			_add_character(rig, rig.pose(clip, time), Transform3D(turn, Vector3(x, y, 0.0)))
			_add_scale_figure(Vector3(x - 0.62, y, -1.0))


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 4:
		return false
	var saved: Error = root.get_texture().get_image().save_png(_out)
	print("contact sheet %s: %s" % [_out, error_string(saved)])
	return true


func _add_character(rig: PartRig, pose: Array[Transform3D], place: Transform3D) -> void:
	for index: int in rig.bones.size():
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = rig.meshes[index]
		part.transform = place * pose[index]
		root.add_child(part)


func _add_scale_figure(at: Vector3) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.74, 0.78)
	var block: BoxMesh = BoxMesh.new()
	block.size = Vector3(0.12, SCALE_FIGURE_HEIGHT, 0.12)
	block.material = material
	var figure: MeshInstance3D = MeshInstance3D.new()
	figure.mesh = block
	figure.position = at + Vector3(0.0, SCALE_FIGURE_HEIGHT / 2.0, 0.0)
	root.add_child(figure)
