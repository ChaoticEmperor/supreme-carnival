class_name Pickup
extends Area3D
## Something lying on the ground that the player collects by walking over it:
## an ammo box, a medkit or a story note. Grey-box look: a small coloured box.

signal collected(pickup: Pickup)

enum Kind { AMMO, MEDKIT, NOTE }

const GROUP: StringName = &"pickups"
const COLOURS: Dictionary[Kind, Color] = {
	Kind.AMMO: Color(0.85, 0.7, 0.2),
	Kind.MEDKIT: Color(0.85, 0.2, 0.2),
	Kind.NOTE: Color(0.92, 0.92, 0.85),
}

@export var kind: Kind = Kind.AMMO
@export_range(0.5, 5.0, 0.1, "suffix:m") var reach: float = 1.2
@export var box_size: Vector3 = Vector3(0.5, 0.35, 0.5)
## The box turns slowly so that it catches the eye.
@export_range(0.0, 360.0, 1.0, "degrees") var turn_per_second: float = 60.0

var _visual: MeshInstance3D


func _ready() -> void:
	add_to_group(GROUP)
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = reach
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = sphere
	add_child(collider)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = COLOURS[kind]
	material.emission_enabled = true
	material.emission = COLOURS[kind] * 0.35
	var box: BoxMesh = BoxMesh.new()
	box.size = box_size if kind != Kind.NOTE else Vector3(0.45, 0.05, 0.6)
	box.material = material
	_visual = MeshInstance3D.new()
	_visual.mesh = box
	_visual.position.y = 0.5
	add_child(_visual)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_visual.rotate_y(deg_to_rad(turn_per_second) * delta)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		collected.emit(self)
