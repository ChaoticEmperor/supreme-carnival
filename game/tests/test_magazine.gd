extends GutTest
## Tests for scripts/combat/magazine.gd: ammunition and reload states.

var _magazine: Magazine


func before_each() -> void:
	_magazine = Magazine.new(12, 20, 1.0)


func test_starts_full() -> void:
	assert_eq(_magazine.rounds, 12)
	assert_eq(_magazine.reserve, 20)
	assert_true(_magazine.can_fire())


func test_each_shot_uses_one_round() -> void:
	assert_true(_magazine.fire())
	assert_eq(_magazine.rounds, 11)


func test_an_empty_magazine_cannot_fire() -> void:
	for i: int in 12:
		_magazine.fire()
	assert_eq(_magazine.rounds, 0)
	assert_false(_magazine.fire())
	assert_eq(_magazine.rounds, 0, "never negative")


func test_a_full_magazine_does_not_reload() -> void:
	assert_false(_magazine.start_reload())


func test_reload_takes_its_time_and_blocks_firing() -> void:
	_magazine.fire()
	assert_true(_magazine.start_reload())
	assert_true(_magazine.is_reloading())
	assert_false(_magazine.fire(), "no shots during a reload")
	_magazine.update(0.5)
	assert_true(_magazine.is_reloading(), "not finished half way")
	assert_eq(_magazine.rounds, 11)
	_magazine.update(0.6)
	assert_false(_magazine.is_reloading())
	assert_eq(_magazine.rounds, 12)
	assert_eq(_magazine.reserve, 19, "one spare round was used")


func test_a_second_reload_cannot_start_during_the_first() -> void:
	_magazine.fire()
	_magazine.start_reload()
	assert_false(_magazine.start_reload())


func test_reload_uses_only_the_spares_that_are_left() -> void:
	var small: Magazine = Magazine.new(12, 5, 1.0)
	for i: int in 12:
		small.fire()
	small.start_reload()
	small.update(1.0)
	assert_eq(small.rounds, 5)
	assert_eq(small.reserve, 0)
	assert_false(small.start_reload(), "nothing left to reload with")


func test_pickups_add_spare_rounds() -> void:
	_magazine.add_reserve(10)
	assert_eq(_magazine.reserve, 30)
	_magazine.add_reserve(-4)
	assert_eq(_magazine.reserve, 30, "negative pickups are ignored")


func test_signals_tell_the_display() -> void:
	watch_signals(_magazine)
	_magazine.fire()
	_magazine.start_reload()
	_magazine.update(1.0)
	assert_signal_emit_count(_magazine, "changed", 2, "once for the shot, once for the reload")
	assert_signal_emitted(_magazine, "reload_started")
	assert_signal_emitted(_magazine, "reload_finished")
