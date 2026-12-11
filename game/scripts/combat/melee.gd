class_name Melee
extends Node3D
## Close-range swing (the lumberjack axe): hurts and pushes back everything in an
## arc in front.

## Sent for every swing, with the bodies it hit.
signal swung(hits: Array[Node3D])

@export_range(1.0, 500.0, 1.0) var damage: float = 40.0
@export_range(0.5, 5.0, 0.1, "suffix:m") var reach: float = 2.4
@export_range(10.0, 360.0, 5.0, "degrees") var arc_degrees: float = 140.0
## How hard a hit body is pushed away, in metres per second.
@export_range(0.0, 30.0, 0.5, "suffix:m/s") var knockback: float = 7.0
@export_range(0.05, 5.0, 0.05, "suffix:s") var cooldown: float = 0.65

var _cooldown_left: float = 0.0


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)


func is_ready() -> bool:
	return _cooldown_left <= 0.0


## Swings along `direction`. `owner_body` is never hit. Returns false while cooling down.
func swing(direction: Vector3, owner_body: CollisionObject3D = null) -> bool:
	if not is_ready():
		return false
	_cooldown_left = cooldown
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = reach
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	if owner_body != null:
		query.exclude = [owner_body.get_rid()]
	var hits: Array[Node3D] = []
	for found: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 32):
		var body: Node3D = found["collider"] as Node3D
		var health: HealthComponent = HealthComponent.of(body)
		if health == null or health.is_dead():
			continue
		# The sphere already limits the distance; the extra reach allows for body width.
		if not AimAssist.in_arc(global_position, direction, body.global_position, arc_degrees, reach + 1.0):
			continue
		health.take_damage(damage)
		if body.has_method(&"push"):
			var away: Vector3 = body.global_position - global_position
			away.y = 0.0
			body.call(&"push", away.normalized() * knockback)
		hits.append(body)
	for node: Node in get_tree().get_nodes_in_group(HordeManager.GROUP):
		var horde: HordeManager = node as HordeManager
		for index: int in HordeQueries.in_arc(horde.positions, horde.alive, global_position, direction, arc_degrees, reach):
			var away: Vector3 = horde.positions[index] - global_position
			away.y = 0.0
			horde.damage(index, damage, away.normalized() * knockback)
			hits.append(horde)
	swung.emit(hits)
	return true
