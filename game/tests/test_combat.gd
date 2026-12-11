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
	_player.combat.pistol_enabled = true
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
	zombie.health.max_health = 200.0
	zombie.health.health = 200.0
	assert_true(melee.swing(_player.facing(), _player))
	assert_eq(zombie.health.health, 200.0 - melee.damage)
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


func test_aim_assist_ignores_a_zombie_behind_the_player() -> void:
	var zombie: Zombie = _zombie_at(Vector3(0.0, 0.0, 6.0))
	await wait_physics_frames(3)
	assert_lt(_player.combat.aim_direction().z, -0.9, "the shot still goes forwards")
	Input.action_press("fire")
	await wait_physics_frames(20)
	Input.action_release("fire")
	assert_eq(zombie.health.health, zombie.max_health, "no shooting over the shoulder")


func test_the_body_turns_first_and_the_gun_fires_after() -> void:
	var zombie: Zombie = _zombie_at(Vector3(5.0, 0.0, -5.0))
	await wait_physics_frames(3)
	Input.action_press("fire")
	await wait_physics_frames(2)
	var pistol: Pistol = _player.combat.pistol
	assert_eq(pistol.magazine.rounds, pistol.magazine_size, "no shot while still turning")
	assert_lt(_player.facing().x, 0.6, "the body has not snapped round")
	await wait_physics_frames(18)
	Input.action_release("fire")
	assert_lt(pistol.magazine.rounds, pistol.magazine_size, "it fired once it was lined up")
	assert_lt(zombie.health.health, zombie.max_health, "and hit")


func test_without_the_pistol_the_fire_input_swings_the_axe() -> void:
	_player.combat.pistol_enabled = false
	var zombie: Zombie = _zombie_at(Vector3(0.6, 0.0, -1.6))
	var deaths: Array[Zombie] = []
	zombie.died.connect(func(dead: Zombie) -> void: deaths.append(dead))
	await wait_physics_frames(3)
	Input.action_press("fire")
	await wait_physics_frames(6)
	Input.action_release("fire")
	assert_eq(deaths.size(), 1, "one axe blow kills an ordinary zombie")
	assert_eq(_player.combat.pistol.magazine.rounds, _player.combat.pistol.magazine_size, "no shot was fired")
	assert_true(_player.axe.is_swinging(), "the axe is seen swinging")


func test_an_axe_press_during_the_recovery_is_not_lost() -> void:
	_player.combat.pistol_enabled = false
	var melee: Melee = _player.combat.melee
	melee.cooldown = 0.2
	melee.swing(Vector3.FORWARD, _player)
	watch_signals(melee)
	# A short tap while the first swing still recovers.
	Input.action_press("melee")
	await wait_physics_frames(2)
	Input.action_release("melee")
	assert_signal_emit_count(melee, "swung", 0, "not ready yet")
	await wait_seconds(0.3)
	assert_signal_emit_count(melee, "swung", 1, "the remembered press swings as soon as it can")
