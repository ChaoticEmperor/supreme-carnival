class_name WaveDirector
extends Node
## Sends the horde in waves. Each wave has a budget of zombies that rises with
## its number. They appear a few at a time in a ring around the player, just
## out of sight, so they close in from every side (or at a map edge if no
## spot in the ring is free).

signal wave_started(number: int, budget: int)
signal wave_cleared(number: int)

## Zombies in the first wave.
@export_range(1, 200, 1) var base_budget: int = 8
## Extra zombies for every wave after the first.
@export_range(0, 100, 1) var budget_growth: int = 6
## Seconds between two spawns inside a wave.
@export_range(0.05, 10.0, 0.05, "suffix:s") var spawn_interval: float = 0.6
## Zombies appear this far inside the walls.
@export_range(0.5, 20.0, 0.5, "suffix:m") var edge_inset: float = 2.5
## The ring around the player in which zombies appear. The near side must be out of view.
@export_range(5.0, 80.0, 0.5, "suffix:m") var ring_min: float = 17.0
@export_range(5.0, 80.0, 0.5, "suffix:m") var ring_max: float = 26.0

var horde: HordeManager
var wave: int = 0
var world_size: float = 100.0

var _to_spawn: int = 0
var _spawn_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Zombies in wave `number`, never more than the pool can hold.
static func budget_for(number: int, base: int, growth: int, pool: int) -> int:
	return mini(base + growth * maxi(number - 1, 0), pool)


func setup(the_horde: HordeManager, size_of_world: float) -> void:
	horde = the_horde
	world_size = size_of_world


func start_wave(number: int) -> void:
	wave = number
	_to_spawn = budget_for(number, base_budget, budget_growth, horde.pool_size)
	_spawn_left = 0.0
	wave_started.emit(wave, _to_spawn)


## Ends the wave at once. Zombies already on the map stay.
func stop() -> void:
	wave = 0
	_to_spawn = 0


func is_wave_running() -> bool:
	return wave > 0 and (_to_spawn > 0 or horde.alive_count() > 0)


## Wakes one zombie at a free spot in the ring around the horde's target, or at an
## edge if the ring has none. Returns its index or -1.
func spawn_zombie() -> int:
	var centre: Vector3 = horde.target.global_position
	var limit: float = world_size / 2.0 - edge_inset
	for attempt: int in 12:
		var angle: float = _rng.randf_range(0.0, TAU)
		var spot: Vector3 = centre + Vector3(cos(angle), 0.0, sin(angle)) * _rng.randf_range(ring_min, ring_max)
		spot.y = 0.0
		if absf(spot.x) <= limit and absf(spot.z) <= limit and not horde.field.is_blocked_at(spot):
			return horde.spawn(spot)
	return spawn_at_edge()


## Wakes one zombie at a free spot on a random edge. Returns its index or -1.
func spawn_at_edge() -> int:
	var half: float = world_size / 2.0 - edge_inset
	for attempt: int in 12:
		var along: float = _rng.randf_range(-half, half)
		var spot: Vector3 = [
			Vector3(along, 0.0, -half), Vector3(along, 0.0, half),
			Vector3(-half, 0.0, along), Vector3(half, 0.0, along),
		][_rng.randi_range(0, 3)]
		if not horde.field.is_blocked_at(spot):
			return horde.spawn(spot)
	return -1


func _physics_process(delta: float) -> void:
	if horde == null or wave == 0:
		return
	if _to_spawn > 0:
		_spawn_left -= delta
		if _spawn_left <= 0.0 and spawn_zombie() >= 0:
			_to_spawn -= 1
			_spawn_left = spawn_interval
	elif horde.alive_count() == 0:
		var cleared: int = wave
		wave = 0
		wave_cleared.emit(cleared)
