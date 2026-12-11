class_name FollowCamera
extends Camera3D
## Angled top-down camera that follows a target smoothly and can shake.

## The node to follow. Set by whoever builds the level.
var target: Node3D

## Where the camera sits relative to the target (up and towards the player's side).
@export var offset: Vector3 = Vector3(0.0, 19.0, 12.5)
## How wide the view is. A narrow angle from far away gives the flat, almost
## map-like look of the owner's reference pictures (docs/ART_DIRECTION.md).
@export_range(20.0, 100.0, 1.0, "degrees") var view_angle: float = 32.0
## How quickly the camera catches up. Higher is tighter.
@export_range(0.5, 30.0, 0.5) var smoothing: float = 6.0
## The view is moved this far towards where the target faces, so more of what lies
## ahead is on screen. 0 switches it off.
@export_range(0.0, 6.0, 0.1, "suffix:m") var look_ahead: float = 1.8
## How quickly the view shifts when the target turns. Low, so a quick turn does not swing it.
@export_range(0.2, 10.0, 0.1) var look_ahead_smoothing: float = 1.5
## Shake fades out over this many seconds.
@export_range(0.05, 2.0, 0.05, "suffix:s") var shake_fade_time: float = 0.3

var _focus: Vector3 = Vector3.ZERO
var _lead: Vector3 = Vector3.ZERO
var _shake_strength: float = 0.0
var _shake_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	fov = view_angle
	# The camera is moved every drawn frame, so Godot must not smooth it a second time.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	snap_to_target()


func _process(delta: float) -> void:
	if is_instance_valid(target):
		# The smoothed position between two physics steps, so the target never looks blurred.
		var target_now: Vector3 = target.get_global_transform_interpolated().origin
		_lead = smoothed(_lead, wanted_lead(), look_ahead_smoothing, delta)
		_focus = smoothed(_focus, target_now + _lead, smoothing, delta)
	var jitter: Vector3 = Vector3.ZERO
	if _shake_left > 0.0:
		_shake_left = maxf(_shake_left - delta, 0.0)
		var amount: float = _shake_strength * (_shake_left / shake_fade_time)
		jitter = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0) * amount
	global_position = _focus + offset + jitter
	look_at(_focus + jitter, Vector3.UP)


## Shakes the view. Strength is the largest wobble in metres.
func shake(strength: float) -> void:
	_shake_strength = maxf(strength, _shake_strength if _shake_left > 0.0 else 0.0)
	_shake_left = shake_fade_time


## Jumps straight to the target, with no glide. Use after a teleport or at the start.
func snap_to_target() -> void:
	if is_instance_valid(target):
		_lead = wanted_lead()
		_focus = target.global_position + _lead
	global_position = _focus + offset
	look_at(_focus, Vector3.UP)


## The shift towards where the target faces. Targets without a `facing` method get none.
func wanted_lead() -> Vector3:
	if look_ahead <= 0.0 or not is_instance_valid(target) or not target.has_method(&"facing"):
		return Vector3.ZERO
	var facing: Vector3 = target.call(&"facing")
	return Vector3(facing.x, 0.0, facing.z).normalized() * look_ahead


func is_shaking() -> bool:
	return _shake_left > 0.0


## Moves a point towards a goal, the same amount per second at any frame rate.
static func smoothed(from: Vector3, to: Vector3, rate: float, delta: float) -> Vector3:
	return from.lerp(to, 1.0 - exp(-rate * delta))
