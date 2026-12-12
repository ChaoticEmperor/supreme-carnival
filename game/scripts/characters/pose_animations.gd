class_name PoseAnimations
extends RefCounted
## Turns the pose tables (art_src/anim/README.md) into ordinary Godot animations for
## the kit's skeleton, once, and keeps them in one library that every character's
## AnimationPlayer shares.

const TABLES: String = "res://assets/anim/%s.json"
const CLIPS: PackedStringArray = [
	"zombie_shamble_loop", "zombie_attack", "zombie_hit", "zombie_death",
	"player_idle", "player_run", "player_axe", "player_hit", "player_death",
]
## The name of the skeleton node inside a ModularCharacter; the animations address it.
const SKELETON: String = "Skeleton3D"
const KEYS_PER_SECOND: float = 30.0

static var _library: AnimationLibrary


## The shared library, built the first time it is asked for.
static func library() -> AnimationLibrary:
	if _library == null:
		_library = AnimationLibrary.new()
		for clip_name: String in CLIPS:
			var clip: PoseClip = PoseClip.load_file(TABLES % clip_name)
			if clip != null:
				_library.add_animation(clip_name, to_animation(clip, CharacterKit.shared()))
	return _library


## One clip as a Godot animation: a turn track for every bone (so a bone a clip does
## not name returns to rest) and a shift track for the hips and any bone the clip moves.
static func to_animation(clip: PoseClip, kit: CharacterKit) -> Animation:
	var animation: Animation = Animation.new()
	animation.length = clip.length
	animation.loop_mode = Animation.LOOP_LINEAR if clip.loop else Animation.LOOP_NONE
	var steps: int = maxi(ceili(clip.length * KEYS_PER_SECOND), 1)
	var moved: PackedStringArray = clip.bones()
	for entry: Array in CharacterKit.BONES:
		var bone: String = entry[0]
		var path: NodePath = NodePath("%s:%s" % [SKELETON, bone])
		var turns: int = animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(turns, path)
		var shifts: int = -1
		if bone == "hips" or (moved.has(bone) and clip.shift_at(bone, 0.0) != Vector3.ZERO):
			shifts = animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(shifts, path)
		for step: int in steps + 1:
			var time: float = clip.length * float(step) / float(steps)
			# A looping clip's last key repeats its first.
			var sample: float = 0.0 if clip.loop and step == steps else time
			animation.rotation_track_insert_key(turns, time, clip.turn_at(bone, sample))
			if shifts >= 0:
				animation.position_track_insert_key(shifts, time, kit.rest_of(bone) + clip.shift_at(bone, sample))
	return animation
