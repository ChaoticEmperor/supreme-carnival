class_name HordeSteering
extends RefCounted
## The decision step of one zombie: where it wants to go right now.

## Zombies this close to the target walk straight at it instead of reading the field.
const DIRECT_DISTANCE: float = 2.5

## Follow the flow field (or go straight when close), and keep apart from the others.
static func wanted_velocity(
	horde: HordeManager, index: int, goal: Vector3, hash: SpatialHash, speed: float
) -> Vector3:
	var here: Vector3 = horde.positions[index]
	var to_goal: Vector3 = Vector3(goal.x - here.x, 0.0, goal.z - here.z)
	var distance: float = to_goal.length()
	var way: Vector3 = Vector3.ZERO
	if distance <= horde.attack_range * 0.8:
		way = Vector3.ZERO
	elif distance <= DIRECT_DISTANCE:
		way = to_goal / distance
	else:
		way = horde.field.direction_at(here)
		if way == Vector3.ZERO:
			way = to_goal / distance
	var apart: Vector3 = Vector3.ZERO
	for other: int in hash.near(here):
		if other == index:
			continue
		var away: Vector3 = here - horde.positions[other]
		away.y = 0.0
		var gap: float = away.length()
		if gap < horde.separation_radius and gap > 0.001:
			apart += away / gap * (1.0 - gap / horde.separation_radius)
	return way * speed + apart * horde.separation_strength
