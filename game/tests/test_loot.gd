extends GutTest
## Tests for pickups, loot placement, the inventory and healing
## (pickup.gd, loot_spawner.gd, inventory.gd) and the day and night light.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var _player: Player
var _loot: LootSpawner
var _balance: Balance


func before_each() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_child_autofree(_player)
	_balance = Balance.new()
	_balance.pistol_enabled = true
	var field: FlowField = FlowField.new(60.0, 1.0)
	field.block_box(AABB(Vector3(5.0, 0.0, 5.0), Vector3(10.0, 2.0, 10.0)), 0.0)
	_loot = LootSpawner.new()
	add_child_autofree(_loot)
	_loot.setup(field, _player, _balance, 60.0)


func after_each() -> void:
	Input.action_release("heal")


func test_the_day_s_loot_is_placed_on_free_ground() -> void:
	_loot.place_for_day(1)
	assert_eq(_loot.pickups_left(), 5 + 2 + 2, "ammo, medkits and notes of day one")
	for node: Node in _loot.get_children():
		var spot: Vector3 = (node as Pickup).position
		assert_false(_loot.field.is_blocked_at(spot), "not inside an obstacle")
		assert_lte(maxf(absf(spot.x), absf(spot.z)), 30.0 - _loot.edge_margin, "not at the very edge")
		assert_gte(spot.distance_to(_player.global_position), _loot.spacing, "not under the player")


func test_an_ammo_box_adds_spare_rounds() -> void:
	var before: int = _player.combat.pistol.magazine.reserve
	var box: Pickup = _loot.place(Pickup.Kind.AMMO)
	watch_signals(_loot)
	box.collected.emit(box)
	assert_eq(_player.combat.pistol.magazine.reserve, before + _balance.rounds_per_ammo_box)
	assert_signal_emitted_with_parameters(_loot, "pickup_collected", [Pickup.Kind.AMMO])
	assert_true(box.is_queued_for_deletion())


func test_walking_over_a_pickup_collects_it() -> void:
	var note: Pickup = _loot.place(Pickup.Kind.NOTE)
	note.position = Vector3(0.5, 0.0, 0.0)
	await wait_physics_frames(4)
	assert_eq(_player.inventory.notes, 1)


func test_medkits_stay_on_the_ground_when_the_bag_is_full() -> void:
	_player.inventory.max_medkits = 1
	var first: Pickup = _loot.place(Pickup.Kind.MEDKIT)
	var second: Pickup = _loot.place(Pickup.Kind.MEDKIT)
	first.collected.emit(first)
	second.collected.emit(second)
	assert_eq(_player.inventory.medkits, 1)
	assert_false(second.is_queued_for_deletion(), "left for later")


func test_the_heal_button_uses_a_medkit() -> void:
	_player.inventory.add_medkit()
	_player.health.take_damage(70.0)
	Input.action_press("heal")
	await wait_physics_frames(3)
	assert_eq(_player.health.health, 80.0, "30 plus the medkit's 50")
	assert_eq(_player.inventory.medkits, 0)


func test_no_medkit_is_wasted_at_full_health_or_when_there_is_none() -> void:
	assert_false(_player.inventory.use_medkit(_player.health, 50.0), "none to use")
	_player.inventory.add_medkit()
	assert_false(_player.inventory.use_medkit(_player.health, 50.0), "nothing to heal")
	assert_eq(_player.inventory.medkits, 1)


func test_the_light_is_bright_by_day_and_dark_at_night() -> void:
	var light: DayNightLight = DayNightLight.new()
	add_child_autofree(light)
	assert_eq(light.targets(GameState.Phase.DAY, 0.5).x, 0.0, "no darkness at midday")
	assert_eq(light.targets(GameState.Phase.NIGHT, 0.5).x, 1.0, "full darkness at night")
	assert_eq(light.targets(GameState.Phase.DUSK, 0.5).y, 1.0, "warm light at dusk")
	assert_gt(light.targets(GameState.Phase.DAY, 0.5).z, light.targets(GameState.Phase.DAY, 0.0).z, "the sun is highest at midday")
	assert_gt(light.day_energy, light.night_energy * 2.0)
