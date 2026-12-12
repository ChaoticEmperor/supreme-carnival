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

## How many poses each clip is cut into.
@export_range(4, 120, 1) var shamble_frames: int = 24
@export_range(4, 120, 1) var attack_frames: int = 16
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
	var shamble: PoseClip = PoseClip.load_file(SHAMBLE_TABLE)
	var attack: PoseClip = PoseClip.load_file(ATTACK_TABLE)
	_shamble = rig.bake(shamble, shamble_frames)
	_attack = rig.bake(attack, attack_frames)
	_shamble_length = shamble.length
	_attack_length = attack.length
	_was_alive.resize(horde.pool_size)
	_yaw.resize(horde.pool_size)
	_cycle.resize(horde.pool_size)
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


func _physics_process(delta: float) -> void:
	if horde == null:
		return
	_step += 1
	redrawn = 0
	var centre: Vector3 = horde.target.global_position if is_instance_valid(horde.target) else Vector3.ZERO
	for index: int in horde.pool_size:
		var lives: bool = horde.alive[index] == 1
		if not lives and _was_alive[index] == 0:
			continue
		var fresh: bool = lives and _was_alive[index] == 0
		# Out of view and nothing special happening: this zombie takes its turn every few steps.
		if lives and not fresh and (index + _step) % far_update_every != 0 \
				and horde.positions[index].distance_squared_to(centre) > far_distance * far_distance:
			_cycle[index] = fposmod(_cycle[index] + delta * idle_rate / _shamble_length, 1.0)
			continue
		redrawn += 1
		if fresh:
			_cycle[index] = _rng.randf()
		var root: Transform3D = placement(index) if lives else _hidden()
		var frame: Array = frame_for(index, delta) if lives else []
		for part: int in batches.size():
			if not wears(part, index):
				continue
			batches[part].set_instance_transform(index, root * (frame[bone_of_batch[part]] as Transform3D) if lives else root)
			if fresh or not lives:
				# A zombie that woke up or died must not glide between the two places.
				batches[part].reset_instance_physics_interpolation(index)
		_was_alive[index] = 1 if lives else 0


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


## The pose of zombie `index` now: the attack while it strikes, otherwise the shamble,
## played faster for faster zombies. Moves the zombie's own clock on by `delta`.
func frame_for(index: int, delta: float) -> Array:
	var since_attack: float = horde.since_attack[index]
	if since_attack < _attack_length:
		return _attack[mini(int(since_attack / _attack_length * attack_frames), attack_frames - 1)]
	var rate: float = maxf(horde.velocities[index].length() / reference_speed, idle_rate)
	_cycle[index] = fposmod(_cycle[index] + delta * rate / _shamble_length, 1.0)
	return _shamble[mini(int(_cycle[index] * shamble_frames), shamble_frames - 1)]


func _hidden() -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -100.0, 0.0))
