class_name HordeView
extends MultiMeshInstance3D
## Draws the whole horde in one batch: one grey-box capsule per living zombie.
## It only reads the horde's arrays; it decides nothing.

@export_range(0.5, 3.0, 0.05, "suffix:m") var body_height: float = 1.7
@export var body_colour: Color = Color(0.35, 0.5, 0.3)

var horde: HordeManager

var _was_alive: PackedByteArray
var _yaw: PackedFloat32Array


## Call once, after the horde has been set up.
func setup(the_horde: HordeManager) -> void:
	horde = the_horde
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = body_colour
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = horde.body_radius
	capsule.height = body_height
	capsule.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = capsule
	multimesh.instance_count = horde.pool_size
	multimesh.visible_instance_count = horde.pool_size
	_was_alive.resize(horde.pool_size)
	_yaw.resize(horde.pool_size)
	# The horde covers the whole map, so it must never be culled as one small object.
	custom_aabb = AABB(Vector3(-500.0, -5.0, -500.0), Vector3(1000.0, 20.0, 1000.0))
	for index: int in horde.pool_size:
		multimesh.set_instance_transform(index, _hidden())


func _physics_process(_delta: float) -> void:
	if horde == null:
		return
	for index: int in horde.pool_size:
		var lives: bool = horde.alive[index] == 1
		if not lives and _was_alive[index] == 0:
			continue
		if not lives:
			multimesh.set_instance_transform(index, _hidden())
			multimesh.reset_instance_physics_interpolation(index)
			_was_alive[index] = 0
			continue
		multimesh.set_instance_transform(index, placement(index))
		if _was_alive[index] == 0:
			# A zombie that just woke up must not glide in from where the last one died.
			multimesh.reset_instance_physics_interpolation(index)
			_was_alive[index] = 1


## Where zombie `index` is drawn: standing on its position, facing the way it walks.
func placement(index: int) -> Transform3D:
	var velocity: Vector3 = horde.velocities[index]
	if velocity.length() > 0.2:
		_yaw[index] = atan2(-velocity.x, -velocity.z)
	var place: Vector3 = horde.positions[index] + Vector3.UP * (body_height / 2.0)
	return Transform3D(Basis(Vector3.UP, _yaw[index]), place)


func _hidden() -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -100.0, 0.0))
