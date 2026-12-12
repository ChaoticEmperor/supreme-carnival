extends Node3D
## The style target (docs/STYLE_BIBLE.md): a small standalone scene that shows the look
## the whole game is to have, before anything else is changed. A corner of an island:
## one coast cottage, a run of cliff blocks, pines, autumn bushes, a boardwalk that
## becomes a dock, stylized water, and the sun, sky and haze that go with them.
## Seen from the game camera's angle. Everything is built in code, in batches.

const MODELS: String = "res://assets/models/%s.glb"

## The sun: how high it stands, where it comes from, its colour and strength.
@export_range(10.0, 90.0, 1.0, "degrees") var sun_height: float = 50.0
@export_range(-180.0, 180.0, 1.0, "degrees") var sun_turn: float = 38.0
@export var sun_colour: Color = Color(1.0, 0.93, 0.8)
@export_range(0.0, 4.0, 0.05) var sun_energy: float = 0.82
## The sky's light, which fills every shadow: cool blue, so shaded faces are never grey or black.
@export var ambient_colour: Color = Color(0.56, 0.68, 0.88)
@export_range(0.0, 2.0, 0.05) var ambient_energy: float = 0.34
@export var sky_colour: Color = Color(0.66, 0.82, 0.93)
## Haze towards the horizon, in the sky's colour. Very thin.
@export_range(0.0, 0.05, 0.0005) var haze_density: float = 0.0012
## Where the game camera sits relative to what it looks at (follow_camera.gd).
@export var camera_offset: Vector3 = Vector3(0.0, 19.0, 12.5)
@export_range(20.0, 100.0, 1.0, "degrees") var view_angle: float = 32.0
@export var look_at_point: Vector3 = Vector3(1.0, 0.0, 0.5)
## 1 is the game camera's distance; more pulls back along the same line for an overview.
@export_range(0.5, 4.0, 0.05) var view_distance: float = 1.0
## How far the water lies below the sand.
@export_range(0.0, 2.0, 0.05, "suffix:m") var water_drop: float = 0.3

const GAME_SCENE: String = "res://scenes/maps/village.tscn"

var batches: Dictionary[String, PropBatch] = {}

var _numbers: Label
var _frames: int = 0
var _since: float = 0.0


func _ready() -> void:
	_add_light()
	var shore: PackedVector2Array = PackedVector2Array([
		Vector2(-40, -40), Vector2(11, -40), Vector2(12.5, -9), Vector2(10.5, -4.5), Vector2(11.5, -1),
		Vector2(9, 2.2), Vector2(4, 3.6), Vector2(-2, 3.0), Vector2(-7, 4.4), Vector2(-12, 3.8), Vector2(-40, 5),
	])
	_add_flat("Sand", shore, 0.0, Palette.SAND_WARM)
	_add_flat("Grass", PackedVector2Array([
		Vector2(-40, -40), Vector2(8.5, -40), Vector2(9.5, -8), Vector2(7.5, -3.5), Vector2(8, -1),
		Vector2(5.5, 0.6), Vector2(1, 0.2), Vector2(-3, 1.2), Vector2(-8, 1.6), Vector2(-13, 0.8), Vector2(-40, 2),
	]), 0.03, Palette.GRASS_SUN)
	# A deeper green where the ground is shaded by use: round the house and under the trees.
	_add_flat("GrassDeep", PackedVector2Array([
		Vector2(-12, -9), Vector2(-5, -10.5), Vector2(2, -9.5), Vector2(4.5, -6), Vector2(2.5, -1.4),
		Vector2(-2, -0.6), Vector2(-7, -1.2), Vector2(-11, -3.5),
	]), 0.05, Palette.PINE_SUN.lerp(Palette.GRASS_SUN, 0.45))
	var water: WaterPlane = WaterPlane.new()
	water.name = "Water"
	water.position.y = -water_drop
	add_child(water)
	water.deep_distance = 10.0
	water.build(shore)
	_add("bld_cottage_a", [_place(-3.5, -4.0, 14.0)])
	_add("env_cliff_a", [_place(10.8, -8.0, 84.0), _place(-9.5, 4.6, 6.0, -0.5)])
	_add("env_rock_c", [_place(8.6, 1.2, 40.0), _place(-2.6, 2.6, 130.0, -0.1, 0.7)])
	_add("env_tree_pine_d", [_place(-9.5, -6.5, 0.0), _place(3.4, -8.2, 50.0, 0.0, 1.12)])
	_add("env_tree_pine_e", [_place(-7.2, -3.6, 20.0)])
	_add("env_bush_a", [_place(1.6, -2.6, 0.0), _place(-7.4, -0.6, 140.0, 0.0, 0.85)])
	# A boardwalk from the door that becomes a dock over the water.
	_add("prop_dock_a", [_place(1.2, 1.5, 78.0, -0.4), _place(2.0, 5.4, 78.0, -0.4), _place(2.8, 9.3, 78.0, -0.4)])
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.fov = view_angle
	add_child(camera)
	camera.position = look_at_point + camera_offset * view_distance
	camera.look_at(look_at_point, Vector3.UP)
	camera.make_current()
	_add_readout()


## Frames per second and draw calls, and a way back to the game, for looking at this on a phone.
func _add_readout() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Readout"
	add_child(layer)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	layer.add_child(column)
	_numbers = Label.new()
	_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_numbers.add_theme_font_size_override(&"font_size", 30)
	_numbers.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_numbers.add_theme_constant_override(&"outline_size", 8)
	column.add_child(_numbers)
	var back: Button = Button.new()
	back.text = tr("BACK TO GAME")
	back.add_theme_font_size_override(&"font_size", 30)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(GAME_SCENE))
	column.add_child(back)


func _process(delta: float) -> void:
	_frames += 1
	_since += delta
	if _since < 0.5:
		return
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_numbers.text = tr("STYLE TARGET  %s\nFPS %d   DRAWS %d") % [BuildInfo.LABEL, roundi(float(_frames) / _since), draws]
	_frames = 0
	_since = 0.0


static func _place(x: float, z: float, turn_degrees: float, y: float = 0.0, scale: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn_degrees)).scaled(Vector3.ONE * scale), Vector3(x, y, z))


func _add(model: String, places: Array[Transform3D]) -> void:
	var batch: PropBatch = PropBatch.new()
	batch.name = model.to_pascal_case()
	add_child(batch)
	batch.setup(load(MODELS % model) as PackedScene, places)
	batches[model] = batch


func _add_light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-sun_height, sun_turn, 0.0)
	sun.light_color = sun_colour
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_blur = 1.4
	add_child(sun)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = sky_colour
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient_colour
	environment.ambient_light_energy = ambient_energy
	environment.fog_enabled = haze_density > 0.0
	environment.fog_light_color = sky_colour
	environment.fog_density = haze_density
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "World"
	world.environment = environment
	add_child(world)


## A flat coloured shape lying on the ground at height `y`.
func _add_flat(flat_name: String, outline: PackedVector2Array, y: float, colour: Color) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	for corner: Vector2 in outline:
		points.append(Vector3(corner.x, y, corner.y))
		normals.append(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(outline)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var flat: MeshInstance3D = MeshInstance3D.new()
	flat.name = flat_name
	flat.mesh = mesh
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flat)
