class_name WaterPlane
extends MeshInstance3D
## A flat sheet of stylized water round an island (assets/shaders/water.gdshader).
## The sheet is a grid; every corner stores how far it is from the shore, measured once
## here, which is all the shader needs for the shallows, the foam and the deep water.
## Nothing reads the screen's depth, so it is cheap on phones.

const SHADER: Shader = preload("res://assets/shaders/water.gdshader")

## Length of each side of the square sheet, and of one grid cell.
@export_range(10.0, 1000.0, 1.0, "suffix:m") var size: float = 120.0
@export_range(0.5, 20.0, 0.5, "suffix:m") var cell: float = 2.0
## The water is "deep" this far from the shore.
@export_range(1.0, 200.0, 1.0, "suffix:m") var deep_distance: float = 22.0
@export var shallow_colour: Color = Palette.WATER_SHALLOW
@export var deep_colour: Color = Palette.WATER_DEEP
@export var foam_colour: Color = Palette.FOAM


## Builds the sheet round a shore given as an outline on the ground (x, z).
func build(shore: PackedVector2Array) -> void:
	var steps: int = int(size / cell)
	var points: PackedVector3Array = PackedVector3Array()
	var colours: PackedColorArray = PackedColorArray()
	var normals: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for row: int in steps + 1:
		for column: int in steps + 1:
			var at: Vector2 = Vector2(-size / 2.0 + float(column) * cell, -size / 2.0 + float(row) * cell)
			points.append(Vector3(at.x, 0.0, at.y))
			normals.append(Vector3.UP)
			colours.append(Color(clampf(distance_to_shore(at, shore) / deep_distance, 0.0, 1.0), 0.0, 0.0))
	for row: int in steps:
		for column: int in steps:
			var corner: int = row * (steps + 1) + column
			indices.append_array([corner, corner + 1, corner + steps + 1, corner + 1, corner + steps + 2, corner + steps + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var sheet: ArrayMesh = ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"shallow_colour", shallow_colour)
	material.set_shader_parameter(&"deep_colour", deep_colour)
	material.set_shader_parameter(&"foam_colour", foam_colour)
	sheet.surface_set_material(0, material)
	mesh = sheet
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How far a point is from the shore's outline: 0 on it or inside the land.
static func distance_to_shore(at: Vector2, shore: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(at, shore):
		return 0.0
	var nearest: float = INF
	for index: int in shore.size():
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(at, shore[index], shore[(index + 1) % shore.size()])
		nearest = minf(nearest, at.distance_to(closest))
	return nearest
