class_name SpatialHash
extends RefCounted
## Sorts points into square cells so that "who is near me?" only has to look at
## the nine cells around a point, not at every zombie.

var cell_size: float

var _cells: Dictionary[Vector2i, PackedInt32Array] = {}


func _init(size_of_cell: float = 2.0) -> void:
	cell_size = size_of_cell


func clear() -> void:
	_cells.clear()


func key_of(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / cell_size), floori(point.z / cell_size))


## Files item number `id` under the cell that holds `point`.
func insert(id: int, point: Vector3) -> void:
	var key: Vector2i = key_of(point)
	if not _cells.has(key):
		_cells[key] = PackedInt32Array()
	_cells[key].append(id)


## The ids in the cell of `point` and the eight cells around it.
func near(point: Vector3) -> PackedInt32Array:
	var centre: Vector2i = key_of(point)
	var found: PackedInt32Array = PackedInt32Array()
	for z: int in range(centre.y - 1, centre.y + 2):
		for x: int in range(centre.x - 1, centre.x + 2):
			var key: Vector2i = Vector2i(x, z)
			if _cells.has(key):
				found.append_array(_cells[key])
	return found
