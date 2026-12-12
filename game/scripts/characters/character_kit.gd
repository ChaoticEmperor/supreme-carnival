class_name CharacterKit
extends RefCounted
## The part kit for modular characters, read once from the model chr_kit_base
## (art_src/specs/chr_kit_base.md): the skeleton's bones and joints, and one mesh for
## every body part and every optional piece. Every character shares these meshes.

const MODEL: PackedScene = preload("res://assets/models/chr_kit_base.glb")
## The skeleton, parents before children: each bone and the bone it hangs from.
const BONES: Array[Array] = [
	["hips", ""], ["chest", "hips"], ["head", "chest"],
	["left_upper_arm", "chest"], ["left_lower_arm", "left_upper_arm"], ["left_hand", "left_lower_arm"],
	["right_upper_arm", "chest"], ["right_lower_arm", "right_upper_arm"], ["right_hand", "right_lower_arm"],
	["left_upper_leg", "hips"], ["left_lower_leg", "left_upper_leg"], ["left_foot", "left_lower_leg"],
	["right_upper_leg", "hips"], ["right_lower_leg", "right_upper_leg"], ["right_foot", "right_lower_leg"],
]
## What separates a piece's bone from its own name, as in head__hat_straw.
const PIECE_MARK: String = "__"

static var _shared: CharacterKit
static var _plain_material: StandardMaterial3D

## Where each bone's joint is at rest, measured from the feet.
var joints: Dictionary[String, Vector3] = {}
## The mesh of each part: "head" is the body part, "head__hat_straw" a piece on it.
var meshes: Dictionary[String, Mesh] = {}


## The kit, loaded the first time it is asked for.
static func shared() -> CharacterKit:
	if _shared == null:
		_shared = CharacterKit.new()
		_shared._read(MODEL)
	return _shared


## The bone a part hangs from: "head" for both "head" and "head__hat_straw".
static func bone_of(part: String) -> String:
	return part.get_slice(PIECE_MARK, 0)


static func parent_of(bone: String) -> String:
	for entry: Array in BONES:
		if entry[0] == bone:
			return entry[1]
	return ""


## Every optional piece in the kit, sorted.
func pieces() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for part: String in meshes:
		if part.contains(PIECE_MARK):
			names.append(part)
	names.sort()
	return names


## A bone's place at rest, measured from the bone it hangs from.
func rest_of(bone: String) -> Vector3:
	var parent: String = parent_of(bone)
	return joints[bone] - (joints[parent] if parent != "" else Vector3.ZERO)


## Where every bone is at `time` of a clip, measured from the feet, in the order of BONES.
func pose(clip: PoseClip, time: float) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	var index_of: Dictionary[String, int] = {}
	for entry: Array in BONES:
		var bone: String = entry[0]
		var local: Transform3D = Transform3D(Basis(clip.turn_at(bone, time)), rest_of(bone) + clip.shift_at(bone, time))
		places.append(places[index_of[entry[1]]] * local if entry[1] != "" else local)
		index_of[bone] = places.size() - 1
	return places


## A copy of a part's mesh with no colours of its own, so that a batch can give every
## copy its own colour. All such copies share one material.
func plain_mesh(part: String) -> ArrayMesh:
	if _plain_material == null:
		_plain_material = StandardMaterial3D.new()
		_plain_material.vertex_color_use_as_albedo = true
		_plain_material.vertex_color_is_srgb = true
		_plain_material.roughness = 1.0
	var plain: ArrayMesh = ArrayMesh.new()
	var source: Mesh = meshes[part]
	for surface: int in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(surface)
		arrays[Mesh.ARRAY_COLOR] = null
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		plain.surface_set_material(surface, _plain_material)
	return plain


func _read(model: PackedScene) -> void:
	var scene: Node = model.instantiate()
	var marker: String = String(scene.name) + "_mesh_"
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if not String(part.name).begins_with(marker):
			continue
		var part_name: String = String(part.name).trim_prefix(marker)
		meshes[part_name] = part.mesh
		if not part_name.contains(PIECE_MARK):
			joints[part_name] = part.position
	scene.free()
	for entry: Array in BONES:
		if not joints.has(entry[0]):
			push_error("The character kit has no part for the bone %s." % entry[0])
