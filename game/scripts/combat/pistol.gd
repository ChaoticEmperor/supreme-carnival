class_name Pistol
extends Node3D
## Hitscan pistol: an instant straight shot that hurts the first thing it hits.

## Sent for every shot, hit or miss, with where it started and ended.
signal fired(from: Vector3, to: Vector3, hit: Node)
signal dry_fired

@export_range(1, 100, 1) var magazine_size: int = 12
@export_range(0, 999, 1) var reserve_rounds: int = 48
@export_range(0.1, 10.0, 0.1, "suffix:s") var reload_time: float = 1.4
@export_range(1.0, 500.0, 1.0) var damage: float = 15.0
@export_range(1.0, 100.0, 1.0, "suffix:m") var shot_range: float = 30.0
## Shortest time between two shots.
@export_range(0.02, 2.0, 0.01, "suffix:s") var shot_interval: float = 0.22
## How long the white shot line stays visible.
@export_range(0.0, 0.5, 0.01, "suffix:s") var tracer_time: float = 0.06

var magazine: Magazine

var _cooldown: float = 0.0
var _tracer: MeshInstance3D
var _tracer_left: float = 0.0


func _ready() -> void:
	magazine = Magazine.new(magazine_size, reserve_rounds, reload_time)
	_build_tracer()


func _physics_process(delta: float) -> void:
	magazine.update(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _tracer_left > 0.0:
		_tracer_left -= delta
		_tracer.visible = _tracer_left > 0.0


func reload() -> bool:
	return magazine.start_reload()


## Fires one shot from this node's position along `direction`. `shooter` is never hit.
## Returns true if a round was used.
func fire(direction: Vector3, shooter: CollisionObject3D = null) -> bool:
	if _cooldown > 0.0:
		return false
	if not magazine.fire():
		if not magazine.is_reloading():
			dry_fired.emit()
			magazine.start_reload()
		return false
	_cooldown = shot_interval
	var from: Vector3 = global_position
	var to: Vector3 = from + direction.normalized() * shot_range
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	if shooter != null:
		query.exclude = [shooter.get_rid()]
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var hit: Node = null
	if not result.is_empty():
		to = result["position"]
		hit = result["collider"] as Node
	# The horde's zombies are not physics bodies, so they are tested separately.
	# One of them standing nearer than the wall or body found above takes the shot.
	for node: Node in get_tree().get_nodes_in_group(HordeManager.GROUP):
		var horde: HordeManager = node as HordeManager
		var index: int = HordeQueries.first_hit(
			horde.positions, horde.alive, horde.body_radius, from, direction, from.distance_to(to)
		)
		if index >= 0:
			to = Vector3(horde.positions[index].x, from.y, horde.positions[index].z)
			horde.damage(index, damage)
			hit = horde
	var health: HealthComponent = HealthComponent.of(hit)
	if health != null:
		health.take_damage(damage)
	_show_tracer(from, to)
	fired.emit(from, to, hit)
	return true


func _build_tracer() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.95, 0.7)
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.04, 0.04, 1.0)
	box.material = material
	_tracer = MeshInstance3D.new()
	_tracer.name = "Tracer"
	_tracer.mesh = box
	_tracer.top_level = true
	# The shot line jumps to a new place each shot; it must not glide there.
	_tracer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tracer.visible = false
	add_child(_tracer)


func _show_tracer(from: Vector3, to: Vector3) -> void:
	var length: float = from.distance_to(to)
	if length < 0.01 or tracer_time <= 0.0:
		return
	_tracer.global_position = (from + to) / 2.0
	_tracer.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	_tracer.scale = Vector3(1.0, 1.0, length)
	_tracer.visible = true
	_tracer_left = tracer_time
