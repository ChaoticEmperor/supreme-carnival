class_name StyleStage
extends Node3D
## What the style scenes share (docs/STYLE_BIBLE.md): the sun, sky and haze, flat ground
## shapes, models placed in batches, and a readout with a way back to the game.
## style_target.gd and island_study.gd build their scenes with these.

const MODELS: String = "res://assets/models/%s.glb"
const GAME_SCENE: String = "res://scenes/maps/village.tscn"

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
## How dark and how soft-edged the sun's shadows are.
@export_range(0.0, 1.0, 0.05) var shadow_strength: float = 1.0
@export_range(0.0, 8.0, 0.1) var shadow_softness: float = 1.4

var batches: Dictionary[String, PropBatch] = {}

var _title: String = ""
var _numbers: Label
var _frames: int = 0
var _since: float = 0.0


static func place(x: float, z: float, turn_degrees: float, y: float = 0.0, scale: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn_degrees)).scaled(Vector3.ONE * scale), Vector3(x, y, z))


func add_models(model: String, places: Array[Transform3D]) -> void:
	var batch: PropBatch = PropBatch.new()
	batch.name = model.to_pascal_case()
	add_child(batch)
	batch.setup(load(MODELS % model) as PackedScene, places)
	batches[model] = batch


func add_light() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-sun_height, sun_turn, 0.0)
	sun.light_color = sun_colour
	sun.light_energy = sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_blur = shadow_softness
	sun.shadow_opacity = shadow_strength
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


## A flat coloured shape lying at height `y`. With `drop` above zero it also gets a wall
## of that height down from its edge, in `side`, so it reads as a slab and not a sheet.
## With `rim` set, every corner gets that colour and one more point in the middle keeps
## `colour`, so the shape fades outwards; such a shape takes no light or shadow.
func add_flat(flat_name: String, outline: PackedVector2Array, y: float, colour: Color, drop: float = 0.0, side: Color = Color.BLACK, rim: Color = Color.TRANSPARENT) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(colour)
	tool.set_normal(Vector3.UP)
	var fades: bool = rim.a > 0.0
	for index: int in Geometry2D.triangulate_polygon(outline) if not fades else PackedInt32Array():
		tool.add_vertex(Vector3(outline[index].x, y, outline[index].y))
	var middle: Vector2 = Vector2.ZERO
	for corner: Vector2 in outline:
		middle += corner / float(outline.size())
	for index: int in outline.size() if fades else 0:
		for corner: Vector2 in [outline[index], outline[(index + 1) % outline.size()], middle]:
			tool.set_color(colour if corner == middle else rim)
			tool.add_vertex(Vector3(corner.x, y, corner.y))
	for index: int in outline.size() if drop > 0.0 else 0:
		var a: Vector2 = outline[index]
		var b: Vector2 = outline[(index + 1) % outline.size()]
		tool.set_color(side)
		tool.set_normal(Vector3(b.y - a.y, 0.0, a.x - b.x).normalized())
		for corner: Vector3 in [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(b.x, y - drop, b.y), Vector3(a.x, y, a.y), Vector3(b.x, y - drop, b.y), Vector3(a.x, y - drop, a.y)]:
			tool.add_vertex(corner)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if fades:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	var flat: MeshInstance3D = MeshInstance3D.new()
	flat.name = flat_name
	flat.mesh = tool.commit()
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flat)


## Frames per second and draw calls, and a way back to the game, for looking at this on a phone.
func add_readout(title: String) -> void:
	_title = title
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
	if _since < 0.5 or _numbers == null:
		return
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_numbers.text = "%s  %s\n%s" % [_title, BuildInfo.LABEL, tr("FPS %d   DRAWS %d") % [roundi(float(_frames) / _since), draws]]
	_frames = 0
	_since = 0.0
