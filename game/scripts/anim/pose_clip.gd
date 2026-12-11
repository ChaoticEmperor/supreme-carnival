class_name PoseClip
extends RefCounted
## One animation clip read from a pose table (art_src/anim/README.md explains the
## file). It answers: how is this bone turned, and how far is it shifted, at time t?

var length: float = 1.0
var loop: bool = false

## For every bone: its key poses as [time, Quaternion] (turns) or [time, Vector3] (shifts).
var _turns: Dictionary[String, Array] = {}
var _shifts: Dictionary[String, Array] = {}


## Reads a clip from a pose table file. Returns null, with an error, if it cannot be read.
static func load_file(path: String) -> PoseClip:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not table is Dictionary:
		push_error("The pose table %s cannot be read." % path)
		return null
	return from_table(table as Dictionary)


static func from_table(table: Dictionary) -> PoseClip:
	var clip: PoseClip = PoseClip.new()
	clip.length = float(table["length"])
	clip.loop = bool(table.get("loop", false))
	for key: Dictionary in table["keys"] as Array:
		var time: float = float(key["t"])
		var turns: Dictionary = key.get("rot", {})
		for bone: String in turns:
			var degrees: Array = turns[bone]
			var turn: Quaternion = Quaternion.from_euler(
				Vector3(deg_to_rad(float(degrees[0])), deg_to_rad(float(degrees[1])), deg_to_rad(float(degrees[2])))
			)
			(clip._turns.get_or_add(bone, []) as Array).append([time, turn])
		var shifts: Dictionary = key.get("pos", {})
		for bone: String in shifts:
			var metres: Array = shifts[bone]
			(clip._shifts.get_or_add(bone, []) as Array).append([time, Vector3(float(metres[0]), float(metres[1]), float(metres[2]))])
	if clip.loop:
		# A looping clip ends in its first pose.
		for keys: Array in clip._turns.values() + clip._shifts.values():
			if float(keys[-1][0]) < clip.length:
				keys.append([clip.length, keys[0][1]])
	return clip


func bones() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray(_turns.keys())
	for bone: String in _shifts:
		if not names.has(bone):
			names.append(bone)
	return names


## How the bone is turned at `time`, measured from its rest pose.
func turn_at(bone: String, time: float) -> Quaternion:
	if not _turns.has(bone):
		return Quaternion.IDENTITY
	return _sample(_turns[bone], time) as Quaternion


## How far the bone is shifted from its rest place at `time`.
func shift_at(bone: String, time: float) -> Vector3:
	if not _shifts.has(bone):
		return Vector3.ZERO
	return _sample(_shifts[bone], time) as Vector3


func _sample(keys: Array, time: float) -> Variant:
	var t: float = fposmod(time, length) if loop else clampf(time, 0.0, length)
	if t <= float(keys[0][0]):
		return keys[0][1]
	for index: int in keys.size() - 1:
		var from: float = float(keys[index][0])
		var to: float = float(keys[index + 1][0])
		if t <= to:
			# Eased, so a limb slows down into each key pose instead of jerking.
			var eased: float = smoothstep(0.0, 1.0, (t - from) / (to - from))
			var a: Variant = keys[index][1]
			var b: Variant = keys[index + 1][1]
			if a is Quaternion:
				return (a as Quaternion).slerp(b as Quaternion, eased)
			return (a as Vector3).lerp(b as Vector3, eased)
	return keys[-1][1]
