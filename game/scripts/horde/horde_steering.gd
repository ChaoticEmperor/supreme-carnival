class_name HordeSteering
extends RefCounted
## The steps of one zombie: deciding where it wants to go, and moving there.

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
	if distance <= horde.attack_range * 0.8 or horde.since_attack[index] < horde.attack_windup:
		# Close enough, or winding up for a blow: stand, but still make room for the others.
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


## Moves one zombie for one physics step, slides it along walls, and lets it attack:
## a wind-up the player can see and step away from, then the blow.
static func move(horde: HordeManager, index: int, goal: Vector3, delta: float) -> void:
	horde.velocities[index] = horde.velocities[index].move_toward(horde.wanted[index], horde.acceleration * delta)
	horde.push[index] = horde.push[index].lerp(Vector3.ZERO, clampf(horde.push_fade * delta, 0.0, 1.0))
	var step: Vector3 = (horde.velocities[index] + horde.push[index]) * delta
	var here: Vector3 = horde.positions[index]
	var field: FlowField = horde.field
	# Try the whole step, then each direction on its own.
	if not field.is_blocked_at(here + step):
		here += step
	elif not field.is_blocked_at(here + Vector3(step.x, 0.0, 0.0)):
		here.x += step.x
	elif not field.is_blocked_at(here + Vector3(0.0, 0.0, step.z)):
		here.z += step.z
	horde.positions[index] = here
	horde.attack_left[index] = maxf(horde.attack_left[index] - delta, 0.0)
	horde.since_hit[index] += delta
	var before: float = horde.since_attack[index]
	horde.since_attack[index] = before + delta
	var gap: float = here.distance_to(Vector3(goal.x, 0.0, goal.z))
	var victim: HealthComponent = HealthComponent.of(horde.target)
	if victim == null or victim.is_dead():
		return
	if before < horde.attack_windup:
		# Winding up: the blow lands only if the target stayed close.
		if horde.since_attack[index] >= horde.attack_windup and gap <= horde.attack_hit_range:
			victim.take_damage(horde.attack_damage)
	elif horde.attack_left[index] <= 0.0 and gap <= horde.attack_range:
		horde.attack_left[index] = horde.attack_cooldown
		horde.since_attack[index] = 0.0
