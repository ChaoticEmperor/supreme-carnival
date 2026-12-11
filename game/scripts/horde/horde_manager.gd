class_name HordeManager
extends Node3D
## Owns every zombie of the horde as plain numbers in arrays, not as nodes:
## a pool that is filled once and reused. Zombies follow the flow field, keep
## apart with a spatial hash, and think in turns (one group per physics step).

signal zombie_died(index: int, at: Vector3)
signal count_changed(alive: int)

const GROUP: StringName = &"horde"

@export_range(1, 500, 1) var pool_size: int = 60
@export_range(1, 8, 1) var think_groups: int = 4
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var move_speed: float = 3.4
## Each zombie is this much faster or slower than the others, so they do not march in step.
@export_range(0.0, 0.5, 0.01) var speed_variation: float = 0.25
## Share of zombies that are runners, and how fast a runner is. Runners are a little
## faster than the player, so running away alone does not work.
@export_range(0.0, 1.0, 0.01) var runner_share: float = 0.15
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var runner_speed: float = 5.4
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var acceleration: float = 14.0
@export_range(1.0, 1000.0, 1.0) var max_health: float = 40.0
@export_range(0.1, 2.0, 0.05, "suffix:m") var body_radius: float = 0.4
@export_range(0.5, 5.0, 0.1, "suffix:m") var attack_range: float = 1.3
@export_range(0.0, 200.0, 1.0) var attack_damage: float = 10.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var attack_cooldown: float = 1.0
## Zombies closer than this push each other apart.
@export_range(0.2, 4.0, 0.1, "suffix:m") var separation_radius: float = 1.0
@export_range(0.0, 20.0, 0.1) var separation_strength: float = 3.0
@export_range(0.5, 30.0, 0.5) var push_fade: float = 8.0
## Seconds between two rebuilds of the flow field.
@export_range(0.05, 2.0, 0.05, "suffix:s") var field_interval: float = 0.35
## Cells of the field worked out per physics step during a rebuild.
@export_range(100, 20000, 100) var field_cells_per_step: int = 2500

var target: Node3D
var field: FlowField
var positions: PackedVector3Array
var velocities: PackedVector3Array
var alive: PackedByteArray

var _health: PackedFloat32Array
var _speed: PackedFloat32Array
var _attack_left: PackedFloat32Array
var _wanted: PackedVector3Array
var _push: PackedVector3Array
var _hash: SpatialHash = SpatialHash.new(2.0)
var _alive_count: int = 0
var _group_turn: int = 0
var _field_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	add_to_group(GROUP)


## Call once: gives the horde its map and what it hunts.
func setup(world_size: float, obstacles: Array[AABB], the_target: Node3D) -> void:
	target = the_target
	field = FlowField.new(world_size, 1.0)
	for box: AABB in obstacles:
		field.block_box(box, body_radius)
	field.build_now(target.global_position)
	positions.resize(pool_size)
	velocities.resize(pool_size)
	_wanted.resize(pool_size)
	_push.resize(pool_size)
	alive.resize(pool_size)
	_health.resize(pool_size)
	_speed.resize(pool_size)
	_attack_left.resize(pool_size)


func alive_count() -> int:
	return _alive_count


## Wakes one pooled zombie at `at`. Returns its index, or -1 if the pool is used up.
func spawn(at: Vector3) -> int:
	var index: int = alive.find(0)
	if index < 0:
		return -1
	alive[index] = 1
	positions[index] = Vector3(at.x, 0.0, at.z)
	velocities[index] = Vector3.ZERO
	_wanted[index] = Vector3.ZERO
	_push[index] = Vector3.ZERO
	_health[index] = max_health
	_attack_left[index] = attack_cooldown * 0.5
	_speed[index] = move_speed * (1.0 + _rng.randf_range(-speed_variation, speed_variation))
	if _rng.randf() < runner_share:
		_speed[index] = runner_speed
	_alive_count += 1
	count_changed.emit(_alive_count)
	return index


## Hurts one zombie and pushes it. Returns true if that killed it.
func damage(index: int, amount: float, push: Vector3 = Vector3.ZERO) -> bool:
	if index < 0 or index >= pool_size or alive[index] == 0:
		return false
	_health[index] -= amount
	_push[index] = push
	if _health[index] > 0.0:
		return false
	alive[index] = 0
	_alive_count -= 1
	zombie_died.emit(index, positions[index])
	count_changed.emit(_alive_count)
	return true


func speed_of(index: int) -> float:
	return _speed[index]


func health_of(index: int) -> float:
	return _health[index] if alive[index] == 1 else 0.0


func _physics_process(delta: float) -> void:
	if field == null or not is_instance_valid(target):
		return
	_update_field(delta)
	_hash.clear()
	for index: int in pool_size:
		if alive[index] == 1:
			_hash.insert(index, positions[index])
	var goal: Vector3 = target.global_position
	for index: int in pool_size:
		if alive[index] == 0:
			continue
		if index % think_groups == _group_turn:
			_wanted[index] = HordeSteering.wanted_velocity(self, index, goal, _hash, _speed[index])
		_move(index, goal, delta)
	_group_turn = (_group_turn + 1) % think_groups


func _update_field(delta: float) -> void:
	if field.is_building():
		field.step(field_cells_per_step)
		return
	_field_left -= delta
	if _field_left <= 0.0:
		_field_left = field_interval
		field.begin(target.global_position)


func _move(index: int, goal: Vector3, delta: float) -> void:
	velocities[index] = velocities[index].move_toward(_wanted[index], acceleration * delta)
	_push[index] = _push[index].lerp(Vector3.ZERO, clampf(push_fade * delta, 0.0, 1.0))
	var step: Vector3 = (velocities[index] + _push[index]) * delta
	var here: Vector3 = positions[index]
	# Slide along walls: try the whole step, then each direction on its own.
	if not field.is_blocked_at(here + step):
		here += step
	elif not field.is_blocked_at(here + Vector3(step.x, 0.0, 0.0)):
		here.x += step.x
	elif not field.is_blocked_at(here + Vector3(0.0, 0.0, step.z)):
		here.z += step.z
	positions[index] = here
	_attack_left[index] = maxf(_attack_left[index] - delta, 0.0)
	if _attack_left[index] <= 0.0 and here.distance_to(Vector3(goal.x, 0.0, goal.z)) <= attack_range:
		var victim: HealthComponent = HealthComponent.of(target)
		if victim != null and not victim.is_dead():
			_attack_left[index] = attack_cooldown
			victim.take_damage(attack_damage)
