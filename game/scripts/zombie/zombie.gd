class_name Zombie
extends CharacterBody3D
## Placeholder zombie: walks straight at its target, hits it when close, and dies.
## Path-finding around obstacles comes with the horde (group 1.3).

signal died(zombie: Zombie)
signal attacked(target: Node3D)

const GROUP: StringName = &"zombies"

@export_range(0.0, 20.0, 0.1, "suffix:m/s") var move_speed: float = 2.6
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var acceleration: float = 20.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s²") var gravity: float = 20.0
@export_range(1.0, 1000.0, 1.0) var max_health: float = 40.0
## The zombie stops and attacks when the target is this close.
@export_range(0.5, 5.0, 0.1, "suffix:m") var attack_range: float = 1.4
@export_range(0.0, 200.0, 1.0) var attack_damage: float = 10.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var attack_cooldown: float = 1.0
## How quickly a knockback push wears off.
@export_range(0.5, 30.0, 0.5) var push_fade: float = 8.0
@export_range(0.1, 2.0, 0.05, "suffix:m") var body_radius: float = 0.4
@export_range(0.5, 3.0, 0.05, "suffix:m") var body_height: float = 1.7
@export var body_colour: Color = Color(0.35, 0.5, 0.3)

## What the zombie walks towards. Set by whoever spawns it.
var target: Node3D
var health: HealthComponent

var _push: Vector3 = Vector3.ZERO
var _attack_left: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	health = HealthComponent.new()
	health.max_health = max_health
	add_child(health)
	health.died.connect(_on_died)
	_build_body()


func _physics_process(delta: float) -> void:
	_attack_left = maxf(_attack_left - delta, 0.0)
	var wanted: Vector3 = Vector3.ZERO
	if is_instance_valid(target):
		var to_target: Vector3 = target.global_position - global_position
		to_target.y = 0.0
		if to_target.length() > attack_range * 0.8:
			wanted = to_target.normalized() * move_speed
		if to_target.length() <= attack_range:
			_try_attack()
		if to_target.length() > 0.05:
			rotation.y = atan2(-to_target.x, -to_target.z)
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, acceleration * delta)
	_push = _push.lerp(Vector3.ZERO, clampf(push_fade * delta, 0.0, 1.0))
	velocity = Vector3(flat.x + _push.x, velocity.y, flat.z + _push.z)
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
	move_and_slide()
	velocity -= Vector3(_push.x, 0.0, _push.z)


## Knocks the zombie back. Called by melee hits.
func push(push_velocity: Vector3) -> void:
	_push = push_velocity


func _try_attack() -> void:
	if _attack_left > 0.0:
		return
	var victim: HealthComponent = HealthComponent.of(target)
	if victim == null or victim.is_dead():
		return
	_attack_left = attack_cooldown
	victim.take_damage(attack_damage)
	attacked.emit(target)


func _on_died() -> void:
	remove_from_group(GROUP)
	died.emit(self)
	queue_free()


func _build_body() -> void:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = body_height
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.name = "Collider"
	collider.shape = shape
	collider.position.y = body_height / 2.0
	add_child(collider)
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
	add_child(mesh)
