class_name ModularHordeView
extends HordeView
## Draws the horde as modular characters, the cheap way. Every zombie is a villager
## put together by CharacterGenerator, but nothing is a node of its own: each kind
## of part in the kit (a chest, a straw hat, a tie ...) is drawn for all zombies in
## one batch, each copy in its own colour, and a zombie that does not wear a piece
## simply has no copy of it. The cost is one draw call per kind of part, however
## many zombies there are. Poses and timing come from HordeView.

## The first zombie's seed; zombie n gets this plus n.
@export var first_seed: int = 100

var looks: Array[Dictionary] = []
var parts: PackedStringArray = PackedStringArray()

## For each batch, one byte per zombie: 1 if it wears that part.
var _wears: Array[PackedByteArray] = []


func setup(the_horde: HordeManager) -> void:
	horde = the_horde
	var kit: CharacterKit = CharacterKit.shared()
	var shamble: PoseClip = PoseClip.load_file(SHAMBLE_TABLE)
	var attack: PoseClip = PoseClip.load_file(ATTACK_TABLE)
	for frame: int in shamble_frames:
		_shamble.append(kit.pose(shamble, shamble.length * float(frame) / float(shamble_frames)))
	for frame: int in attack_frames:
		_attack.append(kit.pose(attack, attack.length * float(frame) / float(maxi(attack_frames - 1, 1))))
	_shamble_length = shamble.length
	_attack_length = attack.length
	_was_alive.resize(horde.pool_size)
	_yaw.resize(horde.pool_size)
	_cycle.resize(horde.pool_size)
	var names: PackedStringArray = CharacterGenerator.archetypes()
	for index: int in horde.pool_size:
		looks.append(CharacterGenerator.generate(names[index % names.size()], first_seed + index, true))
	var bones: PackedStringArray = PackedStringArray()
	for entry: Array in CharacterKit.BONES:
		bones.append(entry[0])
	var candidates: PackedStringArray = bones.duplicate()
	candidates.append_array(kit.pieces())
	for part: String in candidates:
		_add_batch(kit, part, bones.find(CharacterKit.bone_of(part)), not part.contains(CharacterKit.PIECE_MARK))


## The colour zombie `index` has on the part `part`.
func colour_of(index: int, part: String) -> Color:
	var colours: Dictionary = looks[index]["colours"]
	return colours.get(CharacterGenerator.role_of(part), Color.WHITE)


func wears(part: int, index: int) -> bool:
	return _wears[part][index] == 1


func _add_batch(kit: CharacterKit, part: String, bone: int, everyone: bool) -> void:
	var worn: PackedByteArray = PackedByteArray()
	worn.resize(horde.pool_size)
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = kit.plain_mesh(part)
	batch.instance_count = horde.pool_size
	var wearers: int = 0
	for index: int in horde.pool_size:
		var has: bool = everyone or (looks[index]["parts"] as PackedStringArray).has(part)
		worn[index] = 1 if has else 0
		wearers += worn[index]
		batch.set_instance_transform(index, _hidden())
		batch.set_instance_color(index, colour_of(index, part))
	if wearers == 0:
		# Nobody in this horde wears the piece: no batch, no draw call.
		return
	var drawer: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawer.name = part.to_pascal_case()
	drawer.multimesh = batch
	drawer.custom_aabb = AABB(Vector3(-500.0, -5.0, -500.0), Vector3(1000.0, 20.0, 1000.0))
	add_child(drawer)
	batches.append(batch)
	parts.append(part)
	bone_of_batch.append(bone)
	_wears.append(worn)
