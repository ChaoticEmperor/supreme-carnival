extends SceneTree
## Draws four views of one game model with the game's own engine, import and colours:
## front and right side (top row), top and three-quarter (bottom row). The catalogue
## shows this picture, so it shows what the game shows. Run through tools/build_assets.sh:
##   godot --path game -s tools/render_views.gd -- <model.glb> <out.png>
## It needs a screen (or a virtual one, xvfb-run), because Godot draws nothing without.

## How each copy is turned, in degrees (x tips it towards the camera, y turns it): front, right side, top, three-quarter.
const TURNS: Array[Vector3] = [Vector3.ZERO, Vector3(0.0, -90.0, 0.0), Vector3(90.0, 0.0, 0.0), Vector3(25.0, -35.0, 0.0)]

var _frames: int = 0
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var model: PackedScene = load(args[0]) as PackedScene
	_out = args[1]
	root.size = Vector2i(1024, 1024)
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
	var bounds: AABB = _bounds(model)
	var cell: float = bounds.get_longest_axis_size() * 1.3
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = cell * 2.0
	camera.position = Vector3(0.0, 0.0, cell * 10.0)
	camera.far = cell * 30.0
	root.add_child(camera)
	for index: int in TURNS.size():
		var copy: Node3D = model.instantiate() as Node3D
		copy.position = -bounds.get_center()
		var holder: Node3D = Node3D.new()
		holder.add_child(copy)
		# Turn round the upright axis first, then tip towards the camera.
		holder.basis = Basis(Vector3.RIGHT, deg_to_rad(TURNS[index].x)) * Basis(Vector3.UP, deg_to_rad(TURNS[index].y))
		holder.position = Vector3((float(index % 2) - 0.5) * cell, (0.5 - float(index / 2)) * cell, 0.0)
		root.add_child(holder)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 4:
		return false
	var saved: Error = root.get_texture().get_image().save_png(_out)
	print("views %s: %s" % [_out, error_string(saved)])
	return true


## The box round everything the model shows.
func _bounds(model: PackedScene) -> AABB:
	var scene: Node3D = model.instantiate() as Node3D
	var bounds: AABB = AABB()
	var first: bool = true
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var box: AABB = part.transform * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	scene.free()
	return bounds
