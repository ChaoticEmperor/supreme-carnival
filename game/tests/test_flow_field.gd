extends GutTest
## Tests for the horde's map helpers: flow_field.gd, spatial_hash.gd, horde_queries.gd.

var _field: FlowField


func before_each() -> void:
	_field = FlowField.new(20.0, 1.0)


func test_distance_grows_away_from_the_target() -> void:
	_field.build_now(Vector3.ZERO)
	assert_eq(_field.distance_at(Vector3(0.5, 0.0, 0.5)), 0)
	assert_eq(_field.distance_at(Vector3(3.5, 0.0, 0.5)), 3)
	assert_eq(_field.distance_at(Vector3(3.5, 0.0, 2.5)), 5, "steps are counted along the grid")


func test_direction_points_at_the_target_on_open_ground() -> void:
	_field.build_now(Vector3.ZERO)
	assert_lt(_field.direction_at(Vector3(6.5, 0.0, 0.5)).x, -0.9)
	assert_gt(_field.direction_at(Vector3(0.5, 0.0, -6.5)).z, 0.9)


func test_the_way_leads_round_a_wall() -> void:
	# A wall across the middle with a gap at the far right end.
	_field.block_box(AABB(Vector3(-10.0, 0.0, -0.5), Vector3(17.0, 2.0, 1.0)), 0.0)
	_field.build_now(Vector3(0.5, 0.0, -5.5))
	var here: Vector3 = Vector3(0.5, 0.0, 5.5)
	assert_gt(_field.distance_at(here), 20, "much further than the 11 metres straight through")
	var steps: int = 0
	while _field.distance_at(here) > 0 and steps < 200:
		here += _field.direction_at(here) * 0.5
		assert_false(_field.is_blocked_at(here), "the walk never enters the wall")
		steps += 1
	assert_eq(_field.distance_at(here), 0, "walking downhill reaches the target")


func test_a_walled_in_cell_cannot_be_reached() -> void:
	_field.block_box(AABB(Vector3(4.0, 0.0, 4.0), Vector3(3.0, 2.0, 3.0)), 0.0)
	_field.build_now(Vector3.ZERO)
	assert_eq(_field.distance_at(Vector3(5.5, 0.0, 5.5)), FlowField.UNREACHED)
	assert_true(_field.is_blocked_at(Vector3(5.5, 0.0, 5.5)))
	assert_true(_field.is_blocked_at(Vector3(30.0, 0.0, 0.0)), "outside the map counts as blocked")


func test_a_rebuild_can_be_spread_over_frames_and_the_old_field_stays_in_use() -> void:
	_field.build_now(Vector3(-8.5, 0.0, 0.5))
	var before: int = _field.distance_at(Vector3(8.5, 0.0, 0.5))
	_field.begin(Vector3(8.5, 0.0, 0.5))
	assert_false(_field.step(50), "400 cells do not fit in one slice of 50")
	assert_eq(_field.distance_at(Vector3(8.5, 0.0, 0.5)), before, "still the old answer")
	var slices: int = 1
	while not _field.step(50):
		slices += 1
	assert_between(slices, 7, 9)
	assert_eq(_field.distance_at(Vector3(8.5, 0.0, 0.5)), 0, "now the new answer")


func test_spatial_hash_finds_only_nearby_ids() -> void:
	var hash: SpatialHash = SpatialHash.new(2.0)
	hash.insert(1, Vector3(0.5, 0.0, 0.5))
	hash.insert(2, Vector3(1.9, 0.0, -1.0))
	hash.insert(3, Vector3(30.0, 0.0, 30.0))
	var near: PackedInt32Array = hash.near(Vector3(0.0, 0.0, 0.0))
	assert_true(near.has(1) and near.has(2))
	assert_false(near.has(3))
	hash.clear()
	assert_eq(hash.near(Vector3.ZERO).size(), 0)


func test_a_shot_hits_the_nearest_zombie_on_its_line() -> void:
	var positions: PackedVector3Array = [Vector3(0.0, 0.0, -9.0), Vector3(0.2, 0.0, -4.0), Vector3(3.0, 0.0, -2.0), Vector3(0.0, 0.0, -2.0)]
	var alive: PackedByteArray = [1, 1, 1, 0]
	var from: Vector3 = Vector3(0.0, 1.1, 0.0)
	assert_eq(HordeQueries.first_hit(positions, alive, 0.4, from, Vector3.FORWARD, 30.0), 1, "nearest living one")
	assert_eq(HordeQueries.first_hit(positions, alive, 0.4, from, Vector3.FORWARD, 3.0), -1, "a wall at 3 metres stops it")
	assert_eq(HordeQueries.first_hit(positions, alive, 0.4, from, Vector3.BACK, 30.0), -1, "nothing behind")


func test_melee_arc_finds_the_zombies_in_front() -> void:
	var positions: PackedVector3Array = [Vector3(0.0, 0.0, -1.5), Vector3(0.0, 0.0, 1.5), Vector3(1.0, 0.0, -1.0)]
	var alive: PackedByteArray = [1, 1, 1]
	var found: PackedInt32Array = HordeQueries.in_arc(positions, alive, Vector3.ZERO, Vector3.FORWARD, 120.0, 2.0)
	assert_eq(Array(found), [0, 2])
