class_name AxeVisual
extends Node3D
## The player's long lumberjack axe, as grey boxes: a handle and a head. It rests
## over the shoulder and sweeps across the front when swing() is called.
## It only looks the part; the hitting is done by Melee.

@export_range(0.5, 2.5, 0.05, "suffix:m") var handle_length: float = 1.3
@export var handle_colour: Color = Color(0.45, 0.32, 0.2)
@export var head_colour: Color = Color(0.7, 0.72, 0.75)
## Where the hands hold the axe, measured from the feet.
@export var grip: Vector3 = Vector3(0.35, 1.0, -0.15)
## How far the axe sweeps from right to left, and how long that takes.
@export_range(30.0, 300.0, 5.0, "degrees") var sweep_degrees: float = 150.0
@export_range(0.05, 1.0, 0.01, "suffix:s") var sweep_time: float = 0.18
@export_range(0.05, 1.0, 0.01, "suffix:s") var return_time: float = 0.25

var _tween: Tween


func _ready() -> void:
	position = grip
	var handle: BoxMesh = BoxMesh.new()
	handle.size = Vector3(0.1, 0.1, handle_length)
	handle.material = _material(handle_colour)
	var handle_node: MeshInstance3D = MeshInstance3D.new()
	handle_node.name = "Handle"
	handle_node.mesh = handle
	handle_node.position.z = -handle_length / 2.0
	add_child(handle_node)
	var head: BoxMesh = BoxMesh.new()
	head.size = Vector3(0.42, 0.3, 0.1)
	head.material = _material(head_colour)
	var head_node: MeshInstance3D = MeshInstance3D.new()
	head_node.name = "Head"
	head_node.mesh = head
	head_node.position = Vector3(0.18, 0.0, -handle_length + 0.1)
	add_child(head_node)
	rotation = rest_rotation()


## Over the right shoulder, pointing up and a little back.
func rest_rotation() -> Vector3:
	return Vector3(deg_to_rad(70.0), deg_to_rad(-20.0), 0.0)


func is_swinging() -> bool:
	return _tween != null and _tween.is_running()


## Sweeps the axe flat across the front, right to left, then back to the shoulder.
func swing() -> void:
	if _tween != null:
		_tween.kill()
	var half: float = deg_to_rad(sweep_degrees) / 2.0
	rotation = Vector3(0.0, -half, 0.0)
	_tween = create_tween()
	_tween.tween_property(self, "rotation", Vector3(0.0, half, 0.0), sweep_time)
	_tween.tween_property(self, "rotation", rest_rotation(), return_time)


func _material(colour: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	return material
