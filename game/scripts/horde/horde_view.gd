class_name HordeView
extends Node3D
## Draws the whole horde with the zombie model. A zombie is eleven rigid parts;
## each kind of part is drawn for every zombie in one batch, so the horde costs
## eleven draw calls however many zombies there are. The poses come from the
## pose tables, cut into frames once at the start.
## It only reads the horde's arrays; it decides nothing.

const MODEL: PackedScene = preload("res://assets/models/chr_zombie_base.glb")
const SHAMBLE_TABLE: String = "res://assets/anim/zombie_shamble_loop.json"
const ATTACK_TABLE: String = "res://assets/anim/zombie_attack.json"
const HIT_TABLE: String = "res://assets/anim/zombie_hit.json"
const DEATH_TABLE: String = "res://assets/anim/zombie_death.json"

## How many poses each clip is cut into.
@export_range(4, 120, 1) var shamble_frames: int = 24
@export_range(4, 120, 1) var attack_frames: int = 16
@export_range(2, 60, 1) var hit_frames: int = 8
@export_range(4, 120, 1) var death_frames: int = 16
## The walking speed at which the shamble plays at its written speed.
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var reference_speed: float = 3.0
## A zombie that stands still keeps swaying at this share of the normal speed.
@export_range(0.0, 1.0, 0.05) var idle_rate: float = 0.35
## Zombies farther than this from the player are out of view. They are redrawn only on
## every few physics steps, which saves work where nobody can see the difference.
@export_range(5.0, 200.0, 1.0, "suffix:m") var far_distance: float = 24.0
@export_range(1, 12, 1) var far_update_every: int = 4

var horde: HordeManager
var rig: PartRig
var batches: Array[MultiMesh] = []
## For each batch, which entry of a pose's list it follows (its bone).
var bone_of_batch: PackedInt32Array = PackedInt32Array()

var _shamble: Array[Array] = []
var _attack: Array[Array] = []
var _hit: Array[Array] = []
var _death: Array[Array] = []
var _hit_length: float = 0.3
var _death_length: float = 0.8
var _shamble_length: float = 1.0
var _attack_length: float = 1.0
var _was_alive: PackedByteArray
var _yaw: PackedFloat32Array
var _cycle: PackedFloat32Array
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _step: int = 0
## How many zombies were redrawn in the last physics step (for the debug readout and tests).
var redrawn: int = 0


## Call once, after the horde has been set up.
func setup(the_horde: HordeManager) -> void:
	horde = the_horde
	rig = PartRig.from_model(MODEL)
	_load_clips()
	for part: int in rig.bones.size():
		var batch: MultiMesh = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = rig.meshes[part]
		batch.instance_count = horde.pool_size
		for index: int in horde.pool_size:
			batch.set_instance_transform(index, _hidden())
		var drawer: MultiMeshInstance3D = MultiMeshInstance3D.new()
		drawer.name = rig.bones[part].to_pascal_case()
		drawer.multimesh = batch
		# The horde covers the whole map, so a batch must never be culled as one small object.
		drawer.custom_aabb = AABB(Vector3(-500.0, -5.0, -500.0), Vector3(1000.0, 20.0, 1000.0))
		add_child(drawer)
		batches.append(batch)
		bone_of_batch.append(part)


## Reads the four clips and cuts each into frames. Call once the body is known.
func _load_clips() -> void:
	var shamble: PoseClip = PoseClip.load_file(SHAMBLE_TABLE)
	var attack: PoseClip = PoseClip.load_file(ATTACK_TABLE)
	var hit: PoseClip = PoseClip.load_file(HIT_TABLE)
	var death: PoseClip = PoseClip.load_file(DEATH_TABLE)
	_shamble = frames_of(shamble, shamble_frames)
	_attack = frames_of(attack, attack_frames)
	_hit = frames_of(hit, hit_frames)
	_death = frames_of(death, death_frames)
	_shamble_length = shamble.length
	_attack_length = attack.length
	_hit_length = hit.length
	_death_length = death.length
	_was_alive.resize(horde.pool_size)
	_yaw.resize(horde.pool_size)
	_cycle.resize(horde.pool_size)


## A clip cut into `count` poses of this view's body.
func frames_of(clip: PoseClip, count: int) -> Array[Array]:
	return rig.bake(clip, count)


func _physics_process(delta: float) -> void:
	if horde == null:
		return
	_step += 1
	redrawn = 0
	var centre: Vector3 = horde.target.global_position if is_instance_valid(horde.target) else Vector3.ZERO
	for index: int in horde.pool_size:
		var lives: bool = horde.alive[index] == 1
		var seen_before: int = _was_alive[index]
		if not lives and seen_before == 0:
			continue
		# A zombie killed a moment ago is still shown, falling. State 2 marks it.
		var fallen_for: float = horde.clock - horde.died_time[index]
		var falling: bool = not lives and fallen_for < _death_length
		var fresh: bool = lives and seen_before != 1
		# Out of view and nothing special happening: this zombie takes its turn every few steps.
		if lives and not fresh and (index + _step) % far_update_every != 0 \
				and horde.positions[index].distance_squared_to(centre) > far_distance * far_distance:
			_cycle[index] = fposmod(_cycle[index] + delta * idle_rate / _shamble_length, 1.0)
			continue
		redrawn += 1
		if fresh:
			_cycle[index] = _rng.randf()
		var shown: bool = lives or falling
		var root: Transform3D = placement(index) if shown else _hidden()
		var frame: Array = []
		if lives:
			frame = frame_for(index, delta)
		elif falling:
			frame = _death[mini(int(fallen_for / _death_length * death_frames), death_frames - 1)]
		for part: int in batches.size():
			if not wears(part, index):
				continue
			batches[part].set_instance_transform(index, root * (frame[bone_of_batch[part]] as Transform3D) if shown else root)
			if fresh or not shown:
				# A zombie that woke up or was put away must not glide between the two places.
				batches[part].reset_instance_physics_interpolation(index)
		_was_alive[index] = 1 if lives else (2 if falling else 0)


## True if zombie `index` has the part that batch `part` draws. Every box zombie has every part.
func wears(_part: int, _index: int) -> bool:
	return true


## Where zombie `index` stands: on its position, facing the way it walks.
## (The model faces +Z.)
func placement(index: int) -> Transform3D:
	var velocity: Vector3 = horde.velocities[index]
	if velocity.length() > 0.2:
		_yaw[index] = atan2(velocity.x, velocity.z)
	return Transform3D(Basis(Vector3.UP, _yaw[index]), horde.positions[index])


## The pose of zombie `index` now: a flinch just after a hit, the attack while it strikes,
## otherwise the shamble,
## played faster for faster zombies. Moves the zombie's own clock on by `delta`.
func frame_for(index: int, delta: float) -> Array:
	var since_hit: float = horde.since_hit[index]
	if since_hit < _hit_length:
		return _hit[mini(int(since_hit / _hit_length * hit_frames), hit_frames - 1)]
	var since_attack: float = horde.since_attack[index]
	if since_attack < _attack_length:
		return _attack[mini(int(since_attack / _attack_length * attack_frames), attack_frames - 1)]
	var rate: float = maxf(horde.velocities[index].length() / reference_speed, idle_rate)
	_cycle[index] = fposmod(_cycle[index] + delta * rate / _shamble_length, 1.0)
	return _shamble[mini(int(_cycle[index] * shamble_frames), shamble_frames - 1)]


func _hidden() -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -100.0, 0.0))
