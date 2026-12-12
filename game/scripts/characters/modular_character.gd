class_name ModularCharacter
extends Node3D
## One character put together from the kit: its own Skeleton3D, a BoneAttachment3D
## for every bone, the body parts and the chosen pieces hanging from them, and an
## AnimationPlayer that plays the shared animation library. Every character has
## its own pose; the skeleton's layout, the meshes, the materials and the
## animations are shared by all. It faces +Z.

static var _materials: Dictionary[Color, StandardMaterial3D] = {}

var skeleton: Skeleton3D
var player: AnimationPlayer
var look: Dictionary = {}

var _holders: Dictionary[String, BoneAttachment3D] = {}


## Builds (or rebuilds) the character for a look from CharacterGenerator.generate().
func build(the_look: Dictionary) -> void:
	look = the_look
	var kit: CharacterKit = CharacterKit.shared()
	if skeleton == null:
		_build_skeleton(kit)
	for holder: BoneAttachment3D in _holders.values():
		for child: Node in holder.get_children():
			child.queue_free()
	for entry: Array in CharacterKit.BONES:
		_add_part(kit, entry[0])
	for piece: String in look.get("parts", PackedStringArray()) as PackedStringArray:
		_add_part(kit, piece)


## Plays a clip from the shared library, such as "zombie_shamble_loop".
func play(clip: String, speed: float = 1.0) -> void:
	player.play(clip, 0.1, speed)


## Holds the character still at one moment of a clip (for pictures and tests).
func hold(clip: String, time: float) -> void:
	player.play(clip)
	player.seek(time, true)
	player.pause()


## Puts something in the character's hand (or on any bone): it then moves with that bone.
func carry(bone: String, item: Node3D) -> void:
	_holders[bone].add_child(item)


## The parts hanging from a bone: the body part first, then any pieces.
func parts_on(bone: String) -> Array[Node]:
	return _holders[bone].get_children()


func _build_skeleton(kit: CharacterKit) -> void:
	skeleton = Skeleton3D.new()
	skeleton.name = PoseAnimations.SKELETON
	add_child(skeleton)
	for entry: Array in CharacterKit.BONES:
		var bone: int = skeleton.add_bone(entry[0])
		if entry[1] != "":
			skeleton.set_bone_parent(bone, skeleton.find_bone(entry[1]))
		skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, kit.rest_of(entry[0])))
	skeleton.reset_bone_poses()
	for entry: Array in CharacterKit.BONES:
		var holder: BoneAttachment3D = BoneAttachment3D.new()
		holder.name = String(entry[0]).to_pascal_case()
		skeleton.add_child(holder)
		holder.bone_name = entry[0]
		_holders[entry[0]] = holder
	player = AnimationPlayer.new()
	player.name = "Animations"
	add_child(player)
	player.add_animation_library("", PoseAnimations.library())


func _add_part(kit: CharacterKit, part: String) -> void:
	if not kit.meshes.has(part):
		push_error("The character kit has no part named %s." % part)
		return
	var drawn: MeshInstance3D = MeshInstance3D.new()
	drawn.name = part.to_pascal_case()
	drawn.mesh = kit.meshes[part]
	var colours: Dictionary = look.get("colours", {})
	var role: String = CharacterGenerator.role_of(part)
	if colours.has(role):
		drawn.material_override = _material(colours[role])
	_holders[CharacterKit.bone_of(part)].add_child(drawn)


## One plain material per colour, shared by every part of every character in that colour.
static func _material(colour: Color) -> StandardMaterial3D:
	if not _materials.has(colour):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = colour
		material.roughness = 1.0
		_materials[colour] = material
	return _materials[colour]
