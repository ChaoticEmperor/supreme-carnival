class_name PlayerView
extends Node3D
## Draws the player's model (chr_player_base) as rigid parts and poses it from the
## pose tables: standing, running, the axe swing, a flinch when hit, and falling dead.
## It only shows things; the Player tells it what is happening.

const MODEL: PackedScene = preload("res://assets/models/chr_player_base.glb")
const TABLES: String = "res://assets/anim/player_%s.json"
const CLIPS: PackedStringArray = ["idle", "run", "axe", "hit", "death"]

## Faster than this counts as running.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var run_above_speed: float = 0.6
## The run clip is made for this speed; slower running plays it slower.
@export_range(0.5, 20.0, 0.1, "suffix:m/s") var run_clip_speed: float = 5.0
## A change of clip is eased in over this long, so a pose never snaps.
@export_range(0.0, 1.0, 0.01, "suffix:s") var blend_time: float = 0.1

var rig: PartRig
var current: String = "idle"

var _clips: Dictionary[String, PoseClip] = {}
var _parts: Array[MeshInstance3D] = []
var _time: float = 0.0
var _rate: float = 1.0
var _moving: bool = false
var _blend_left: float = 0.0
var _from: Array[Transform3D] = []


func _ready() -> void:
	# The model faces +Z; the player's body faces -Z.
	rotation.y = PI
	rig = PartRig.from_model(MODEL)
	for name_of_clip: String in CLIPS:
		_clips[name_of_clip] = PoseClip.load_file(TABLES % name_of_clip)
	for index: int in rig.bones.size():
		var part: MeshInstance3D = MeshInstance3D.new()
		part.name = rig.bones[index].to_pascal_case()
		part.mesh = rig.meshes[index]
		add_child(part)
		_parts.append(part)
	_show(rig.pose(_clips[current], 0.0))


## Tell the view how fast the player runs over the ground.
func set_speed(speed: float) -> void:
	_moving = speed > run_above_speed
	_rate = clampf(speed / run_clip_speed, 0.5, 1.5) if _moving else 1.0
	if current == "idle" or current == "run":
		_change_to("run" if _moving else "idle")


## Plays a clip that runs once ("axe", "hit" or "death") from its start.
func play_once(clip: String) -> void:
	if current == "death":
		return
	current = ""
	_change_to(clip)


func _process(delta: float) -> void:
	var clip: PoseClip = _clips[current]
	_time += delta * (_rate if current == "run" else 1.0)
	if not clip.loop and _time >= clip.length and current != "death":
		_change_to("run" if _moving else "idle")
		clip = _clips[current]
	var places: Array[Transform3D] = rig.pose(clip, _time)
	if _blend_left > 0.0:
		_blend_left = maxf(_blend_left - delta, 0.0)
		var weight: float = 1.0 - _blend_left / blend_time
		for index: int in places.size():
			places[index] = _from[index].interpolate_with(places[index], weight)
	_show(places)


func _change_to(clip: String) -> void:
	if clip == current:
		return
	current = clip
	_time = 0.0
	_from.clear()
	for part: MeshInstance3D in _parts:
		_from.append(part.transform)
	_blend_left = blend_time


func _show(places: Array[Transform3D]) -> void:
	for index: int in _parts.size():
		_parts[index].transform = places[index]
