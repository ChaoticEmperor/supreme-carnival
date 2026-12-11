extends GutTest
## Tests for scripts/combat/health_component.gd: damage and health limits.

var _health: HealthComponent


func before_each() -> void:
	_health = HealthComponent.new()
	_health.max_health = 50.0
	add_child_autofree(_health)
	watch_signals(_health)


func test_starts_full() -> void:
	assert_eq(_health.health, 50.0)
	assert_false(_health.is_dead())


func test_damage_lowers_health_and_reports_it() -> void:
	assert_eq(_health.take_damage(20.0), 20.0)
	assert_eq(_health.health, 30.0)
	assert_signal_emitted_with_parameters(_health, "damaged", [20.0, 30.0])


func test_health_never_goes_below_zero() -> void:
	assert_eq(_health.take_damage(80.0), 50.0, "only what was left is lost")
	assert_eq(_health.health, 0.0)
	assert_true(_health.is_dead())


func test_died_is_sent_exactly_once() -> void:
	_health.take_damage(50.0)
	_health.take_damage(10.0)
	assert_signal_emit_count(_health, "died", 1)
	assert_signal_emit_count(_health, "damaged", 1, "the dead cannot be hurt again")


func test_zero_or_negative_damage_does_nothing() -> void:
	assert_eq(_health.take_damage(0.0), 0.0)
	assert_eq(_health.take_damage(-5.0), 0.0)
	assert_eq(_health.health, 50.0)
	assert_signal_not_emitted(_health, "damaged")


func test_healing_stops_at_the_maximum() -> void:
	_health.take_damage(30.0)
	assert_eq(_health.heal(100.0), 30.0)
	assert_eq(_health.health, 50.0)
	assert_eq(_health.heal(10.0), 0.0, "nothing to heal when full")


func test_the_dead_cannot_be_healed() -> void:
	_health.take_damage(50.0)
	assert_eq(_health.heal(20.0), 0.0)
	assert_true(_health.is_dead())


func test_found_through_its_owner() -> void:
	var body: Node3D = Node3D.new()
	add_child_autofree(body)
	assert_null(HealthComponent.of(body), "no health yet")
	var health: HealthComponent = HealthComponent.new()
	body.add_child(health)
	assert_eq(HealthComponent.of(body), health)
	assert_null(HealthComponent.of(null))
