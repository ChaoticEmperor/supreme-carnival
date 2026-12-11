class_name FlowField
extends RefCounted
## A grid over the map in which every cell knows how many steps it is from the
## target (the player). A zombie reads the cells around it and walks downhill.
##
## The field is rebuilt a slice at a time (begin, then step each frame), so a
## rebuild never causes a hitch. Until a rebuild is finished the old field is used.

const UNREACHED: int = 1 << 30
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

var cells_per_side: int
var cell_size: float
var half_world: float

var _blocked: PackedByteArray
var _distance: PackedInt32Array
var _work: PackedInt32Array
var _queue: PackedInt32Array
var _head: int = 0
var _building: bool = false


func _init(world_size: float, size_of_cell: float = 1.0) -> void:
	cell_size = size_of_cell
	half_world = world_size / 2.0
	cells_per_side = ceili(world_size / cell_size)
	_blocked.resize(cells_per_side * cells_per_side)
	_distance.resize(_blocked.size())
	_distance.fill(UNREACHED)
	_work.resize(_blocked.size())


## Marks every cell a box touches as not walkable. `margin` widens the box (body width).
func block_box(box: AABB, margin: float) -> void:
	var low: Vector2i = coords_of(box.position - Vector3(margin, 0.0, margin))
	var high: Vector2i = coords_of(box.end + Vector3(margin, 0.0, margin))
	for z: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			_blocked[z * cells_per_side + x] = 1


func coords_of(point: Vector3) -> Vector2i:
	return Vector2i(
		clampi(floori((point.x + half_world) / cell_size), 0, cells_per_side - 1),
		clampi(floori((point.z + half_world) / cell_size), 0, cells_per_side - 1)
	)


func centre_of(coords: Vector2i) -> Vector3:
	return Vector3((coords.x + 0.5) * cell_size - half_world, 0.0, (coords.y + 0.5) * cell_size - half_world)


func is_blocked(coords: Vector2i) -> bool:
	if coords.x < 0 or coords.y < 0 or coords.x >= cells_per_side or coords.y >= cells_per_side:
		return true
	return _blocked[coords.y * cells_per_side + coords.x] == 1


func is_blocked_at(point: Vector3) -> bool:
	var inside: bool = absf(point.x) < half_world and absf(point.z) < half_world
	return not inside or is_blocked(coords_of(point))


## Steps from the cell at `point` to the target, or UNREACHED.
func distance_at(point: Vector3) -> int:
	var coords: Vector2i = coords_of(point)
	return _distance[coords.y * cells_per_side + coords.x]


func is_building() -> bool:
	return _building


## Starts a rebuild towards `target`. Call step() until it returns true.
func begin(target: Vector3) -> void:
	var start: Vector2i = coords_of(target)
	_work.fill(UNREACHED)
	_work[start.y * cells_per_side + start.x] = 0
	_queue.clear()
	_queue.append(start.y * cells_per_side + start.x)
	_head = 0
	_building = true


## Does up to `max_cells` cells of the rebuild. Returns true when the new field is in use.
## This loop runs thousands of times a second, so it is written for speed, not beauty.
func step(max_cells: int) -> bool:
	if not _building:
		return true
	var side: int = cells_per_side
	var last: int = side - 1
	var work: PackedInt32Array = _work
	var blocked: PackedByteArray = _blocked
	var queue: PackedInt32Array = _queue
	var head: int = _head
	var stop: int = mini(head + max_cells, side * side)
	while head < stop and head < queue.size():
		var index: int = queue[head]
		head += 1
		var next_distance: int = work[index] + 1
		var x: int = index % side
		if x > 0 and blocked[index - 1] == 0 and work[index - 1] > next_distance:
			work[index - 1] = next_distance
			queue.append(index - 1)
		if x < last and blocked[index + 1] == 0 and work[index + 1] > next_distance:
			work[index + 1] = next_distance
			queue.append(index + 1)
		if index >= side and blocked[index - side] == 0 and work[index - side] > next_distance:
			work[index - side] = next_distance
			queue.append(index - side)
		if index < side * last and blocked[index + side] == 0 and work[index + side] > next_distance:
			work[index + side] = next_distance
			queue.append(index + side)
	_work = work
	_queue = queue
	_head = head
	if head < queue.size():
		return false
	_work = _distance
	_distance = work
	_building = false
	return true


## Rebuilds in one go. For tests and for the first field of a level.
func build_now(target: Vector3) -> void:
	begin(target)
	step(_blocked.size() + 1)


## The way to walk from `point`: towards the neighbouring cell nearest the target.
## Zero if the target cannot be reached from here.
func direction_at(point: Vector3) -> Vector3:
	var here: Vector2i = coords_of(point)
	var best: int = _distance[here.y * cells_per_side + here.x]
	var best_coords: Vector2i = here
	for offset: Vector2i in NEIGHBOURS:
		var there: Vector2i = here + offset
		if is_blocked(there):
			continue
		# No cutting across the corner of a blocked cell.
		if offset.x != 0 and offset.y != 0:
			if is_blocked(here + Vector2i(offset.x, 0)) or is_blocked(here + Vector2i(0, offset.y)):
				continue
		var distance: int = _distance[there.y * cells_per_side + there.x]
		if distance < best:
			best = distance
			best_coords = there
	if best_coords == here:
		return Vector3.ZERO
	var way: Vector3 = centre_of(best_coords) - point
	way.y = 0.0
	return way.normalized()
