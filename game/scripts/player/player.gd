class_name Player
extends CharacterBody3D
## The player: a capsule that runs around on the ground.
##
## The scene file holds only this node. The collision capsule, the grey
## placeholder mesh, the health and the weapons are built here in code
## (rule 15: grey shapes until phase 2).

signal died

## Top running speed, in metres per second.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var move_speed: float = 5.0
## How fast the player reaches top speed or stops, in metres per second squared.
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var acceleration: float = 40.0
## Downward pull while in the air, in metres per second squared.
@export_range(0.0, 100.0, 0.5, "suffix:m/s²") var gravity: float = 20.0
## How quickly the body turns to face where it is going. Higher is snappier.
@export_range(0.0, 60.0, 0.5) var turn_speed: float = 14.0
## How quickly the body turns towards what it shoots at. Lower is gentler.
@export_range(0.0, 60.0, 0.5) var aim_turn_speed: float = 10.0
@export_range(0.1, 2.0, 0.05, "suffix:m") var body_radius: float = 0.4
@export_range(0.5, 3.0, 0.05, "suffix:m") var body_height: float = 1.8
@export var body_colour: Color = Color(0.75, 0.75, 0.8)
@export_range(1.0, 1000.0, 1.0) var max_health: float = 100.0
## After a shot the body keeps facing the target for this long before it turns to run.
@export_range(0.0, 2.0, 0.05, "suffix:s") var face_hold_time: float = 0.35

var health: HealthComponent
var combat: PlayerCombat
var inventory: Inventory
var axe: AxeVisual

var _body: Node3D
var _face_hold_left: float = 0.0
var _aim_angle: float = 0.0


func _ready() -> void:
	_build_body()
	health = HealthComponent.new()
	health.max_health = max_health
	add_child(health)
	health.died.connect(died.emit)
	inventory = Inventory.new()
	inventory.name = "Inventory"
	add_child(inventory)
	combat = PlayerCombat.new()
	combat.name = "Combat"
	add_child(combat)
	axe = AxeVisual.new()
	axe.name = "Axe"
	_body.add_child(axe)
	combat.melee.swung.connect(func(_hits: Array[Node3D]) -> void: axe.swing())


func _physics_process(delta: float) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if is_dead():
		input = Vector2.ZERO
	var flat: Vector3 = next_flat_velocity(velocity, input, move_speed, acceleration, delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()
	_face_movement(delta)


## The new ground velocity: the old one, pulled towards where the stick points.
## Stick up (y = -1) is "away from the camera", which is -Z in the world.
static func next_flat_velocity(
	current: Vector3, input: Vector2, speed: float, accel: float, delta: float
) -> Vector3:
	var wanted: Vector3 = Vector3(input.x, 0.0, input.y).limit_length(1.0) * speed
	var flat: Vector3 = Vector3(current.x, 0.0, current.z)
	return flat.move_toward(wanted, accel * delta)


func is_dead() -> bool:
	return health != null and health.is_dead()


## The direction the body points, flat on the ground.
func facing() -> Vector3:
	return Vector3(-sin(_body.rotation.y), 0.0, -cos(_body.rotation.y))


## Turns the body towards a direction (for aiming) and holds it there for a moment.
## The turn is eased, so aim assist looks natural; `at_once` skips the easing.
func face(direction: Vector3, at_once: bool = false) -> void:
	if Vector2(direction.x, direction.z).length() < 0.01:
		return
	_aim_angle = atan2(-direction.x, -direction.z)
	_face_hold_left = face_hold_time
	if at_once:
		_body.rotation.y = _aim_angle


func _face_movement(delta: float) -> void:
	_face_hold_left = maxf(_face_hold_left - delta, 0.0)
	if _face_hold_left > 0.0:
		_body.rotation.y = lerp_angle(_body.rotation.y, _aim_angle, clampf(aim_turn_speed * delta, 0.0, 1.0))
		return
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() < 0.1:
		return
	var wanted_angle: float = atan2(-flat.x, -flat.z)
	_body.rotation.y = lerp_angle(_body.rotation.y, wanted_angle, clampf(turn_speed * delta, 0.0, 1.0))


func _build_body() -> void:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = body_height
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "Collider"
	collider.shape = shape
	collider.position.y = body_height / 2.0
	add_child(collider)

	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = body_colour
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = body_radius
	capsule.height = body_height
	capsule.material = material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Capsule"
	mesh.mesh = capsule
	mesh.position.y = body_height / 2.0
	_body.add_child(mesh)
	# A small block on the front, so the facing direction can be seen.
	var nose_mesh: BoxMesh = BoxMesh.new()
	nose_mesh.size = Vector3(body_radius * 0.5, body_radius * 0.5, body_radius)
	nose_mesh.material = material
	var nose: MeshInstance3D = MeshInstance3D.new()
	nose.name = "Nose"
	nose.mesh = nose_mesh
	nose.position = Vector3(0.0, body_height * 0.75, -body_radius)
	_body.add_child(nose)
