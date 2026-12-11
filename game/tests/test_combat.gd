extends GutTest
## Tests for fighting in a small test room: pistol, melee, the zombie and death.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const ZOMBIE_SCENE: PackedScene = preload("res://scenes/zombie/zombie.tscn")

var _player: Player


func before_each() -> void:
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(80.0, 1.0, 80.0)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.add_child(floor_collider)
	floor_body.position.y = -0.5
	add_child_autofree(floor_body)
	_player = PLAYER_SCENE.instantiate() as Player
	add_child_autofree(_player)
	_player.face(Vector3.FORWARD)


func after_each() -> void:
	for action: String in ["fire", "melee", "reload"]:
		Input.action_release(action)


func _zombie_at(spot: Vector3, chases: bool = false) -> Zombie:
	var zombie: Zombie = ZOMBIE_SCENE.instantiate() as Zombie
	zombie.position = spot
	if chases:
		zombie.target = _player
	add_child_autofree(zombie)
	return zombie


func test_pistol_hurts_the_zombie_in_front() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, -6.0))
	await wait_physics_frames(3)
	var pistol: Pistol = _player.combat.pistol
	assert_true(pistol.fire(_player.combat.aim_direction(), _player))
	assert_eq(zombie.health.health, zombie.max_health - pistol.damage)
	assert_eq(pistol.magazine.rounds, pistol.magazine_size - 1)


func test_pistol_cannot_fire_faster_than_its_interval() -> void:
	await wait_physics_frames(2)
	var pistol: Pistol = _player.combat.pistol
	assert_true(pistol.fire(Vector3.FORWARD, _player))
	assert_false(pistol.fire(Vector3.FORWARD, _player), "too soon")
	assert_eq(pistol.magazine.rounds, pistol.magazine_size - 1)


func test_shots_kill_the_zombie() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, -6.0))
	var deaths: Array[Zombie] = []
	zombie.died.connect(func(dead: Zombie) -> void: deaths.append(dead))
	Input.action_press("fire")
	await wait_seconds(1.5)
	Input.action_release("fire")
	assert_eq(deaths.size(), 1, "the zombie died once")
	assert_false(is_instance_valid(zombie), "and was removed")


func test_aim_assist_turns_the_shot_to_a_zombie_slightly_off_centre() -> void:
	var zombie: Zombie = _zombie_at(Vector3(1.0, 0.0, -6.0))
	await wait_physics_frames(3)
	var direction: Vector3 = _player.combat.aim_direction()
	assert_gt(direction.x, 0.05, "the shot leans towards the zombie")
	_player.combat.aim_assist_enabled = false
	assert_almost_eq(_player.combat.aim_direction().x, 0.0, 0.001, "switched off: straight ahead")
	assert_not_null(zombie)


func test_a_wall_blocks_aim_and_shots() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, -8.0))
	var wall_shape: BoxShape3D = BoxShape3D.new()
	wall_shape.size = Vector3(6.0, 4.0, 0.5)
	var wall_collider: CollisionShape3D = CollisionShape3D.new()
	wall_collider.shape = wall_shape
	var wall: StaticBody3D = StaticBody3D.new()
	wall.add_child(wall_collider)
	wall.position = Vector3(0.0, 2.0, -4.0)
	add_child_autofree(wall)
	await wait_physics_frames(3)
	_player.combat.pistol.fire(_player.combat.aim_direction(), _player)
	assert_eq(zombie.health.health, zombie.max_health, "the wall took the shot")


func test_melee_hurts_and_pushes_back() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, -1.5))
	await wait_physics_frames(3)
	var melee: Melee = _player.combat.melee
	assert_true(melee.swing(_player.facing(), _player))
	assert_eq(zombie.health.health, zombie.max_health - melee.damage)
	assert_false(melee.swing(_player.facing(), _player), "cooling down")
	await wait_physics_frames(12)
	assert_lt(zombie.global_position.z, -1.8, "the zombie was knocked back")


func test_melee_misses_a_zombie_behind() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, 1.5))
	await wait_physics_frames(3)
	_player.combat.melee.swing(_player.facing(), _player)
	assert_eq(zombie.health.health, zombie.max_health)


func test_zombie_walks_to_the_player_and_attacks() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, -5.0), true)
	watch_signals(zombie)
	await wait_for_signal(zombie.attacked, 5.0)
	assert_signal_emitted(zombie, "attacked")
	assert_lt(zombie.global_position.distance_to(_player.global_position), zombie.attack_range + 0.3)
	assert_eq(_player.health.health, _player.max_health - zombie.attack_damage)


func test_the_player_can_die_and_then_stops() -> void:
	watch_signals(_player)
	_player.health.take_damage(1000.0)
	assert_signal_emit_count(_player, "died", 1)
	assert_true(_player.is_dead())
	Input.action_press("fire")
	await wait_physics_frames(5)
	Input.action_release("fire")
	assert_eq(_player.combat.pistol.magazine.rounds, _player.combat.pistol.magazine_size, "the dead do not shoot")


func test_aim_assist_finds_a_zombie_behind_the_player() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, 6.0))
	await wait_physics_frames(3)
	assert_gt(_player.combat.aim_direction().z, 0.9, "the shot goes backwards, at the zombie")
	assert_not_null(zombie)


func test_the_body_turns_to_the_target_gently_not_at_once() -> void:
	_player.face(Vector3.BACK)
	assert_gt(_player.facing().dot(Vector3.FORWARD), 0.99, "no jump in the same instant")
	await wait_physics_frames(4)
	var part_way: float = _player.facing().dot(Vector3.BACK)
	assert_between(part_way, -0.99, 0.99, "part of the way after a few frames")
	await wait_physics_frames(12)
	_player.face(Vector3.BACK)
	await wait_physics_frames(12)
	assert_gt(_player.facing().dot(Vector3.BACK), 0.9, "and all the way soon after")
