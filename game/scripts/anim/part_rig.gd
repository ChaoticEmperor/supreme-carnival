class_name PartRig
extends RefCounted
## A character made of rigid parts, one per bone (see art_src/specs/chr_zombie_base.md).
## It knows each part's mesh, where its joint is, and which bone it hangs from,
## and works out where every part is for a pose. No skeleton node and no skinning:
## a part that is bound whole to one bone looks exactly the same.

## Which bone each bone hangs from. A bone not listed hangs from nothing (the hips).
const PARENTS: Dictionary[String, String] = {
	"chest": "hips", "head": "chest", "backpack": "chest", "belt": "hips", "hat": "head",
	"coat": "hips", "hem": "hips", "mantle": "chest", "mantle_trim": "chest",
	"left_upper_arm": "chest", "left_lower_arm": "left_upper_arm",
	"right_upper_arm": "chest", "right_lower_arm": "right_upper_arm",
	"left_upper_leg": "hips", "left_lower_leg": "left_upper_leg",
	"right_upper_leg": "hips", "right_lower_leg": "right_upper_leg",
}

var bones: PackedStringArray = PackedStringArray()
var meshes: Array[Mesh] = []
## Where each bone's joint is when the character stands at rest, in the model's space.
var joints: PackedVector3Array = PackedVector3Array()
## The index of each bone's parent in these lists, or -1.
var parents: PackedInt32Array = PackedInt32Array()


## Builds the rig from an imported character model. Parts are named
## <model>_mesh_<bone>. Parents always come before their children in the lists.
static func from_model(model: PackedScene) -> PartRig:
	var scene: Node = model.instantiate()
	var marker: String = String(scene.name) + "_mesh_"
	var found: Dictionary[String, MeshInstance3D] = {}
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).begins_with(marker):
			found[String(node.name).trim_prefix(marker)] = node as MeshInstance3D
	var rig: PartRig = PartRig.new()
	var waiting: Array[String] = []
	waiting.assign(found.keys())
	waiting.sort()
	while not waiting.is_empty():
		var placed: bool = false
		for bone: String in waiting.duplicate():
			var parent: String = PARENTS.get(bone, "")
			if parent != "" and found.has(parent) and not rig.bones.has(parent):
				continue
			rig.bones.append(bone)
			rig.meshes.append(found[bone].mesh)
			rig.joints.append(found[bone].position)
			rig.parents.append(rig.bones.find(parent))
			waiting.erase(bone)
			placed = true
		if not placed:
			push_error("The character's bones hang from each other in a circle: %s" % ", ".join(waiting))
			break
	scene.free()
	return rig


## Where every part is at `time` of a clip, relative to the character's feet.
func pose(clip: PoseClip, time: float) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for index: int in bones.size():
		var turn: Basis = Basis(clip.turn_at(bones[index], time))
		var shift: Vector3 = clip.shift_at(bones[index], time)
		var parent: int = parents[index]
		if parent < 0:
			places.append(Transform3D(turn, joints[index] + shift))
		else:
			places.append(places[parent] * Transform3D(turn, joints[index] - joints[parent] + shift))
	return places


## The clip cut into `frames` poses, ready to look up while playing: one list per frame.
func bake(clip: PoseClip, frames: int) -> Array[Array]:
	var baked: Array[Array] = []
	for frame: int in frames:
		# A looping clip's last frame stops one step before the end, which equals the start.
		var steps: int = frames if clip.loop else maxi(frames - 1, 1)
		baked.append(pose(clip, clip.length * float(frame) / float(steps)))
	return baked
