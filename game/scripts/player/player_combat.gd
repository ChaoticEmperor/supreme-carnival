class_name PlayerCombat
extends Node3D
## The player's fighting: reads the fire, melee, reload and aim inputs, picks a
## target with aim assist, and uses the pistol and the melee swing.
## It is a child of the Player and sits at the height the shots leave from.

## Aim at the nearest visible zombie. The settings screen will switch this.
@export var aim_assist_enabled: bool = true
## With the pistol off, the fire input swings the axe instead.
@export var pistol_enabled: bool = false
## Aim assist only helps with zombies inside this cone in front of the player. The
## player has to turn roughly towards a zombie; the assist does the rest. 360 is any direction.
@export_range(1.0, 360.0, 1.0, "degrees") var aim_cone_degrees: float = 120.0
## The gun fires only once the body points this close to the chosen zombie.
@export_range(1.0, 90.0, 1.0, "degrees") var fire_alignment_degrees: float = 10.0
@export_range(1.0, 60.0, 0.5, "suffix:m") var aim_range: float = 15.0
## Height the shots leave from, and the height on a zombie that is aimed at.
@export_range(0.2, 2.0, 0.05, "suffix:m") var muzzle_height: float = 1.1
## The aim stick is ignored below this tilt.
@export_range(0.0, 1.0, 0.05) var aim_stick_threshold: float = 0.3
## An axe press made while the last swing still recovers is remembered this long.
@export_range(0.0, 1.0, 0.05, "suffix:s") var swing_buffer: float = 0.25
## Health given back by one medkit. The run director sets it from the balance resource.
@export_range(1.0, 1000.0, 1.0) var heal_amount: float = 50.0

var pistol: Pistol
var melee: Melee

var _player: Player
var _swing_wanted_left: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	position.y = muzzle_height
	pistol = Pistol.new()
	pistol.name = "Pistol"
	add_child(pistol)
	melee = Melee.new()
	melee.name = "Melee"
	add_child(melee)


func _physics_process(delta: float) -> void:
	if _player == null or _player.is_dead():
		return
	var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > aim_stick_threshold:
		_player.face(Vector3(stick.x, 0.0, stick.y))
	var wants_swing: bool = Input.is_action_pressed("melee")
	if Input.is_action_pressed("fire"):
		if pistol_enabled:
			var direction: Vector3 = aim_direction()
			_player.face(direction)
			if is_lined_up(direction):
				pistol.fire(direction, _player)
		else:
			wants_swing = true
	# A press that came a moment too early still counts when the axe is ready again.
	if Input.is_action_just_pressed("melee") or (not pistol_enabled and Input.is_action_just_pressed("fire")):
		_swing_wanted_left = swing_buffer
	_swing_wanted_left = maxf(_swing_wanted_left - delta, 0.0)
	if (wants_swing or _swing_wanted_left > 0.0) and melee.is_ready():
		_swing_wanted_left = 0.0
		# Turn towards the nearest zombie in front, then swing where the body points.
		_player.face(aim_direction())
		melee.swing(_player.facing(), _player)
	if pistol_enabled and Input.is_action_just_pressed("reload"):
		pistol.reload()
	if Input.is_action_just_pressed("heal"):
		_player.inventory.use_medkit(_player.health, heal_amount)


## Where a shot goes now: at the chosen zombie, or straight ahead if there is none.
func aim_direction() -> Vector3:
	var forward: Vector3 = _player.facing()
	if not aim_assist_enabled:
		return forward
	var seen: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(Zombie.GROUP):
		var zombie: Node3D = node as Node3D
		if zombie != null and _can_see(zombie.global_position, zombie):
			seen.append(zombie.global_position + Vector3.UP * muzzle_height)
	for node: Node in get_tree().get_nodes_in_group(HordeManager.GROUP):
		var horde: HordeManager = node as HordeManager
		for index: int in horde.pool_size:
			# The cheap distance test first; the sight test costs a ray.
			if horde.alive[index] == 1 and horde.positions[index].distance_to(global_position) <= aim_range + 2.0:
				if _can_see(horde.positions[index], null):
					seen.append(horde.positions[index] + Vector3.UP * muzzle_height)
	var index: int = AimAssist.pick_target(global_position, forward, seen, aim_cone_degrees, aim_range)
	if index < 0:
		return forward
	return (seen[index] - global_position).normalized()


## True once the body has turned far enough towards `direction` for a shot to look right.
func is_lined_up(direction: Vector3) -> bool:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.is_zero_approx():
		return true
	return rad_to_deg(_player.facing().angle_to(flat)) <= fire_alignment_degrees


## True if nothing solid stands between the muzzle and a zombie standing at `feet`.
## `body` is the zombie's own physics body, if it has one.
func _can_see(feet: Vector3, body: Node3D) -> bool:
	var to: Vector3 = feet + Vector3.UP * muzzle_height
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position, to)
	query.exclude = [_player.get_rid()]
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return result.is_empty() or result["collider"] == body
