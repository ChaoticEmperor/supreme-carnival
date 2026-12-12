extends GutTest
## Tests for the horde (horde_manager.gd, horde_steering.gd, horde_view.gd, wave_director.gd).

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var _player: Player
var _horde: HordeManager


func before_each() -> void:
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(60.0, 1.0, 60.0)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.add_child(floor_collider)
	floor_body.position.y = -0.5
	add_child_autofree(floor_body)
	_player = PLAYER_SCENE.instantiate() as Player
	add_child_autofree(_player)
	_horde = HordeManager.new()
	add_child_autofree(_horde)
	var no_obstacles: Array[AABB] = []
	_horde.setup(60.0, no_obstacles, _player)


func test_the_pool_holds_sixty_and_no_more() -> void:
	for i: int in 60:
		assert_gte(_horde.spawn(Vector3(20.0, 0.0, float(i) * 0.3)), 0)
	assert_eq(_horde.alive_count(), 60)
	assert_eq(_horde.spawn(Vector3(20.0, 0.0, 0.0)), -1, "the pool is used up")


func test_a_dead_zombie_gives_its_place_back() -> void:
	# With no time kept for falling, the place is free at once.
	_horde.corpse_time = -1.0
	var first: int = _horde.spawn(Vector3(10.0, 0.0, 0.0))
	watch_signals(_horde)
	assert_false(_horde.damage(first, 10.0), "hurt, not dead")
	assert_eq(_horde.health_of(first), 30.0)
	assert_true(_horde.damage(first, 100.0), "dead")
	assert_signal_emitted(_horde, "zombie_died")
	assert_eq(_horde.alive_count(), 0)
	assert_false(_horde.damage(first, 10.0), "the dead cannot be hurt")
	assert_eq(_horde.spawn(Vector3(5.0, 0.0, 0.0)), first, "the slot is reused")
	assert_eq(_horde.health_of(first), _horde.max_health, "with full health")


func test_zombies_walk_to_the_player_and_attack() -> void:
	_horde.spawn(Vector3(6.0, 0.0, 0.0))
	await wait_seconds(3.5)
	assert_lt(_horde.positions[0].distance_to(_player.global_position), _horde.attack_range + 0.2)
	assert_lt(_player.health.health, _player.max_health, "the player was hit")


func test_zombies_do_not_pile_onto_one_spot() -> void:
	for i: int in 12:
		_horde.spawn(Vector3(8.0 + float(i % 3) * 0.1, 0.0, float(i) * 0.1))
	_player.health.invulnerable = true
	await wait_seconds(4.0)
	var closest: float = 100.0
	for a: int in 12:
		for b: int in range(a + 1, 12):
			closest = minf(closest, _horde.positions[a].distance_to(_horde.positions[b]))
	assert_gt(closest, 0.3, "no two zombies stand inside each other")


func test_the_pistol_hits_horde_zombies() -> void:
	var index: int = _horde.spawn(Vector3(0.0, 0.0, -6.0))
	await wait_physics_frames(2)
	var pistol: Pistol = _player.combat.pistol
	assert_true(pistol.fire(_player.combat.aim_direction(), _player))
	assert_eq(_horde.health_of(index), _horde.max_health - pistol.damage)


func test_melee_hits_and_pushes_horde_zombies() -> void:
	var index: int = _horde.spawn(Vector3(0.0, 0.0, -1.6))
	_horde.damage(index, -160.0)
	_player.health.invulnerable = true
	await wait_physics_frames(2)
	var melee: Melee = _player.combat.melee
	melee.swing(Vector3.FORWARD, _player)
	assert_eq(_horde.health_of(index), _horde.max_health + 160.0 - melee.damage)
	await wait_physics_frames(8)
	assert_lt(_horde.positions[index].z, -1.75, "knocked back")


func test_the_view_draws_the_zombie_model_in_eleven_batches() -> void:
	var view: HordeView = HordeView.new()
	add_child_autofree(view)
	view.setup(_horde)
	assert_eq(view.batches.size(), 11, "one batch per body part, whatever the size of the horde")
	for batch: MultiMesh in view.batches:
		assert_eq(batch.instance_count, 60)
	var index: int = _horde.spawn(Vector3(7.0, 0.0, 3.0))
	await wait_physics_frames(2)
	# The drawn copies cannot be read back without a screen, so the placement is checked.
	var feet: Vector3 = view.placement(index).origin
	assert_almost_eq(feet.x, _horde.positions[index].x, 0.01)
	assert_almost_eq(feet.z, _horde.positions[index].z, 0.01)
	assert_almost_eq(feet.y, 0.0, 0.01, "standing on the ground")
	var facing: Vector3 = view.placement(index).basis.z
	assert_gt(facing.dot((_player.global_position - _horde.positions[index]).normalized()), 0.9, "the model faces the player it walks to")


func test_a_striking_zombie_plays_the_attack_and_then_shambles_again() -> void:
	var view: HordeView = HordeView.new()
	add_child_autofree(view)
	view.setup(_horde)
	var index: int = _horde.spawn(Vector3(3.0, 0.0, 0.0))
	var head: int = view.rig.bones.find("left_upper_arm")
	var walking: Transform3D = view.frame_for(index, 0.0)[head]
	_horde.since_attack[index] = 0.25
	var striking: Transform3D = view.frame_for(index, 0.0)[head]
	assert_false(walking.is_equal_approx(striking), "the arms do something else while striking")
	_horde.since_attack[index] = 5.0
	assert_true(view.frame_for(index, 0.0)[head].is_equal_approx(walking), "back to the shamble")


func test_wave_budgets_rise_and_stop_at_the_pool_size() -> void:
	assert_eq(WaveDirector.budget_for(1, 8, 6, 60), 8)
	assert_eq(WaveDirector.budget_for(2, 8, 6, 60), 14)
	assert_eq(WaveDirector.budget_for(5, 8, 6, 60), 32)
	assert_eq(WaveDirector.budget_for(40, 8, 6, 60), 60)


func test_waves_spawn_at_the_edges() -> void:
	var waves: WaveDirector = WaveDirector.new()
	add_child_autofree(waves)
	waves.setup(_horde, 60.0)
	for i: int in 20:
		var index: int = waves.spawn_at_edge()
		var spot: Vector3 = _horde.positions[index]
		assert_almost_eq(maxf(absf(spot.x), absf(spot.z)), 30.0 - waves.edge_inset, 0.01, "on an edge")


func test_zombies_appear_in_a_ring_round_the_player_out_of_sight() -> void:
	var waves: WaveDirector = WaveDirector.new()
	add_child_autofree(waves)
	waves.setup(_horde, 60.0)
	var sides: Dictionary[int, bool] = {}
	for i: int in 30:
		var spot: Vector3 = _horde.positions[waves.spawn_zombie()]
		var distance: float = spot.distance_to(_player.global_position)
		assert_between(distance, waves.ring_min - 0.01, waves.ring_max + 0.01, "inside the ring")
		sides[int(signf(spot.x)) * 2 + int(signf(spot.z))] = true
	assert_eq(sides.size(), 4, "they come from every side")


func test_some_zombies_are_runners_faster_than_the_player() -> void:
	_horde.runner_share = 0.5
	var runners: int = 0
	for i: int in 40:
		if _horde.speed_of(_horde.spawn(Vector3(20.0, 0.0, float(i) * 0.4))) > _player.move_speed:
			runners += 1
	assert_between(runners, 8, 32, "about half, as asked")
	assert_gt(_horde.runner_speed, _player.move_speed, "a runner outruns the player")
	assert_lt(_horde.move_speed * (1.0 + _horde.speed_variation), _player.move_speed, "an ordinary zombie does not")


func test_zombies_out_of_view_are_redrawn_only_every_few_steps() -> void:
	var view: HordeView = HordeView.new()
	add_child_autofree(view)
	view.setup(_horde)
	_player.health.invulnerable = true
	for i: int in 8:
		_horde.spawn(Vector3(28.0, 0.0, -8.0 + float(i) * 2.0))
	for i: int in 4:
		_horde.spawn(Vector3(6.0, 0.0, -3.0 + float(i) * 2.0))
	await wait_physics_frames(3)
	var most: int = 0
	var least: int = 100
	for i: int in 8:
		await wait_physics_frames(1)
		most = maxi(most, view.redrawn)
		least = mini(least, view.redrawn)
	assert_gte(least, 4, "the four near zombies are redrawn on every step")
	assert_lte(most, 4 + 4, "the eight far ones take turns, at most a few per step")


func test_a_zombie_warns_before_its_blow_lands() -> void:
	var index: int = _horde.spawn(Vector3(1.0, 0.0, 0.0))
	_horde.attack_left[index] = 0.0
	await wait_physics_frames(3)
	assert_lt(_horde.since_attack[index], _horde.attack_windup, "the attack has begun")
	assert_eq(_player.health.health, _player.max_health, "but nothing hurts during the wind-up")
	await wait_seconds(_horde.attack_windup + 0.1)
	assert_eq(_player.health.health, _player.max_health - _horde.attack_damage, "then the blow lands once")


func test_stepping_away_during_the_wind_up_makes_the_blow_miss() -> void:
	var index: int = _horde.spawn(Vector3(1.0, 0.0, 0.0))
	_horde.attack_left[index] = 0.0
	await wait_physics_frames(3)
	_player.global_position = Vector3(-4.0, 0.0, 0.0)
	await wait_seconds(_horde.attack_windup + 0.1)
	assert_eq(_player.health.health, _player.max_health, "the player got out in time")


func test_a_hurt_zombie_flinches_and_a_killed_one_is_seen_falling() -> void:
	var view: HordeView = HordeView.new()
	add_child_autofree(view)
	view.setup(_horde)
	_player.health.invulnerable = true
	var index: int = _horde.spawn(Vector3(6.0, 0.0, 0.0))
	await wait_physics_frames(3)
	var arm: int = view.rig.bones.find("left_upper_arm")
	var walking: Transform3D = view.frame_for(index, 0.0)[arm]
	_horde.damage(index, 5.0)
	assert_almost_eq(_horde.since_hit[index], 0.0, 0.001)
	assert_false(walking.is_equal_approx(view.frame_for(index, 0.0)[arm]), "the flinch is another pose")
	_horde.damage(index, 1000.0)
	assert_almost_eq(_horde.died_time[index], _horde.clock, 0.001)
	assert_eq(_horde.spawn(Vector3(9.0, 0.0, 0.0)) == index, false, "its place is not given away while it falls")
	await wait_physics_frames(3)
	assert_gt(view.batches[0].get_instance_transform(index).basis.get_scale().x + 1.0, 0.5)
	await wait_seconds(_horde.corpse_time + 0.2)
	_horde.kill_all()
	assert_eq(_horde.spawn(Vector3(9.0, 0.0, 0.0)), index, "afterwards the place is free again")
