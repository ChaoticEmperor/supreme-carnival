class_name AimAssist
extends RefCounted
## Chooses what the player shoots at: the nearest target inside a cone in front.

## The index of the nearest target inside the cone and the range, or -1 for none.
## Height is ignored: everything is compared on the ground plane.
static func pick_target(
	origin: Vector3, forward: Vector3, targets: Array[Vector3], cone_degrees: float, max_range: float
) -> int:
	var flat_forward: Vector3 = Vector3(forward.x, 0.0, forward.z)
	if flat_forward.is_zero_approx():
		return -1
	flat_forward = flat_forward.normalized()
	var half_angle: float = deg_to_rad(cone_degrees) / 2.0
	var best: int = -1
	var best_distance: float = max_range
	for index: int in targets.size():
		var offset: Vector3 = targets[index] - origin
		offset.y = 0.0
		var distance: float = offset.length()
		if distance > best_distance:
			continue
		if cone_degrees < 360.0 and distance > 0.001 and flat_forward.angle_to(offset) > half_angle:
			continue
		best = index
		best_distance = distance
	return best


## True if the point lies inside the arc in front, on the ground plane. Used by melee.
static func in_arc(origin: Vector3, forward: Vector3, point: Vector3, arc_degrees: float, reach: float) -> bool:
	var one: Array[Vector3] = [point]
	return pick_target(origin, forward, one, arc_degrees, reach) == 0
