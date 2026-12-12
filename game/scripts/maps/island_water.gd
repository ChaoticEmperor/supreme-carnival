class_name IslandWater
extends RefCounted
## The island study's painted water (island_study.gd): a sea that changes colour down the
## picture, and soft-edged patches laid on it, which take no light or shadow, and tiled water that does.


## The sea as the camera sees it: bands across the picture, coloured from `rows` top to
## bottom, reaching `reach` times the picture's height, lying at height `y`.
static func sea(camera: Camera3D, rows: Array[Color], reach: float, y: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = camera.size * 0.5 * reach
	var ahead: Vector3 = -camera.basis.z
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
	for row: int in rows.size() - 1:
		for corner: Vector2i in corners:
			var down: float = lerpf(-half, half, float(row + corner.y) / float(rows.size() - 1))
			var from: Vector3 = camera.position + camera.basis.x * half * 3.0 * (float(corner.x) * 2.0 - 1.0) - camera.basis.y * down
			tool.set_color(rows[row + corner.y])
			tool.add_vertex(from + ahead * ((y - from.y) / ahead.y))
	return _finish(tool, false)


## A patch of `colour` in the shape of `outline` at height `y`, fading to nothing over `width` outside it.
static func patch(outline: PackedVector2Array, width: float, y: float, colour: Color) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(colour)
	for index: int in Geometry2D.triangulate_polygon(outline):
		tool.add_vertex(Vector3(outline[index].x, y, outline[index].y))
	var clear: Color = Color(colour, 0.0)
	var side: float = -1.0 if Geometry2D.is_polygon_clockwise(outline) else 1.0
	var count: int = outline.size()
	var outer: PackedVector2Array = PackedVector2Array()
	for index: int in count:
		var before: Vector2 = (outline[index] - outline[(index + count - 1) % count]).normalized()
		var after: Vector2 = (outline[(index + 1) % count] - outline[index]).normalized()
		outer.append(outline[index] + (before + after).normalized().orthogonal() * width * side)
	for index: int in count:
		var next: int = (index + 1) % count
		var band: Array[Vector2] = [outline[index], outline[next], outer[next], outline[index], outer[next], outer[index]]
		for at: int in 6:
			tool.set_color(colour if at in [0, 1, 3] else clear)
			tool.add_vertex(Vector3(band[at].x, y, band[at].y))
	return _finish(tool, true)


## The part of `outline` that square tiles of `cell` metres cover, at height `y`: each tile is `colour`,
## up to `vary` lighter or darker, so the edge is stepped and the surface is faceted. Takes light and shadow.
static func tiles(outline: PackedVector2Array, cell: float, y: float, colour: Color, vary: float) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var box: Rect2 = Rect2(outline[0], Vector2.ZERO)
	for corner: Vector2 in outline:
		box = box.expand(corner)
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	for column: int in ceili(box.size.x / cell):
		for row: int in ceili(box.size.y / cell):
			var at: Vector2 = box.position + Vector2(column, row) * cell
			if not Geometry2D.is_point_in_polygon(at + Vector2.ONE * cell * 0.5, outline):
				continue
			tool.set_color(colour * (1.0 + vary * (2.0 * fposmod(sin(float(column) * 12.9898 + float(row) * 78.233) * 43758.5453, 1.0) - 1.0)))
			for corner: Vector2 in corners:
				tool.add_vertex(Vector3(at.x + corner.x * cell, y, at.y + corner.y * cell))
	return _finish(tool, false, true)


static func _finish(tool: SurfaceTool, see_through: bool, lit: bool = false) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if not lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if see_through:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tool.set_material(material)
	var drawn: MeshInstance3D = MeshInstance3D.new()
	drawn.mesh = tool.commit()
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return drawn
