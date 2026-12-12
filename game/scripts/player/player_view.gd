class_name PlayerView
extends Node3D
## Shows the player as a modular character from the kit (docs/CHARACTERS.md): a
## woodcutter on his own skeleton, playing the shared animations: standing, running,
## the axe swing, a flinch when hit, and falling dead. He carries the axe in his right hand.
## It only shows things; the Player tells it what is happening.

const ARCHETYPE: String = "woodcutter"
const CLIP_PREFIX: String = "player_"
const AXE: PackedScene = preload("res://assets/models/wpn_axe_a.glb")

## Which woodcutter: the seed picks his pieces and colours.
@export var look_seed: int = 1
## Faster than this counts as running.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var run_above_speed: float = 0.6
## The run clip is made for this speed; slower running plays it slower.
@export_range(0.5, 20.0, 0.1, "suffix:m/s") var run_clip_speed: float = 5.0

## Where the right fist closes round the handle, measured from the wrist, and how far
## up the handle from its end the hand holds it.
@export var fist: Vector3 = Vector3(0.0, -0.07, 0.0)
@export_range(0.0, 1.0, 0.01, "suffix:m") var grip_height: float = 0.32

var character: ModularCharacter
## The axe model, carried in the right hand.
var axe: Node3D
var current: String = ""

var _moving: bool = false
var _rate: float = 1.0


func _ready() -> void:
	# The character faces +Z; the player's body faces -Z.
	rotation.y = PI
	character = ModularCharacter.new()
	character.name = "Character"
	add_child(character)
	character.build(CharacterGenerator.generate(ARCHETYPE, look_seed))
	character.player.animation_finished.connect(_on_finished)
	# The handle runs along the hand's forward-up direction; the blade faces where the arm points.
	axe = AXE.instantiate() as Node3D
	axe.name = "Axe"
	axe.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	axe.position = fist + Vector3(0.0, 0.0, -grip_height)
	character.carry("right_hand", axe)
	_change_to("idle")


## Tell the view how fast the player runs over the ground.
func set_speed(speed: float) -> void:
	_moving = speed > run_above_speed
	_rate = clampf(speed / run_clip_speed, 0.5, 1.5) if _moving else 1.0
	if current == "idle" or current == "run":
		_change_to("run" if _moving else "idle")
		character.player.speed_scale = _rate if current == "run" else 1.0


## Plays a clip that runs once ("axe", "hit" or "death") from its start.
func play_once(clip: String) -> void:
	if current == "death":
		return
	current = ""
	character.player.stop()
	_change_to(clip)


func _on_finished(_clip: StringName) -> void:
	if current != "death":
		_change_to("run" if _moving else "idle")


func _change_to(clip: String) -> void:
	if clip == current:
		return
	current = clip
	character.play(CLIP_PREFIX + clip)
	character.player.speed_scale = _rate if clip == "run" else 1.0
