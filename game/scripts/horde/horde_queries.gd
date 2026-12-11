class_name HordeQueries
extends RefCounted
## Geometry questions about the horde, asked by the weapons: which zombie does a
## shot hit, and which zombies stand inside a melee arc. Zombies are upright
## cylinders, so everything is worked out flat on the ground.

## The index of the first living zombie a shot hits within `max_distance`, or -1.
static func first_hit(
	positions: PackedVector3Array, alive: PackedByteArray, radius: float,
	from: Vector3, direction: Vector3, max_distance: float
) -> int:
	var flat: Vector2 = Vector2(direction.x, direction.z)
	if flat.is_zero_approx():
		return -1
	# How far along the shot one metre on the ground is (shots can tilt a little).
	var stretch: float = direction.length() / flat.length()
	flat = flat.normalized()
	var origin: Vector2 = Vector2(from.x, from.z)
	var best: int = -1
	var best_along: float = max_distance / stretch
	for index: int in positions.size():
		if alive[index] == 0:
			continue
		var to_zombie: Vector2 = Vector2(positions[index].x, positions[index].z) - origin
		var along: float = to_zombie.dot(flat)
		if along < 0.0 or along - radius > best_along:
			continue
		var off_line: float = absf(to_zombie.cross(flat))
		if off_line > radius:
			continue
		var entry: float = along - sqrt(radius * radius - off_line * off_line)
		if entry < best_along:
			best_along = maxf(entry, 0.0)
			best = index
	return best


## The indexes of the living zombies inside an arc in front of `origin`.
static func in_arc(
	positions: PackedVector3Array, alive: PackedByteArray,
	origin: Vector3, forward: Vector3, arc_degrees: float, reach: float
) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index: int in positions.size():
		if alive[index] == 1 and AimAssist.in_arc(origin, forward, positions[index], arc_degrees, reach):
			found.append(index)
	return found
