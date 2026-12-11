extends GutTest
## Tests for the run clock (autoload/game_state.gd) and the balance numbers.

var _balance: Balance


func before_each() -> void:
	_balance = Balance.new()
	_balance.day_length = 10.0
	_balance.dusk_length = 2.0
	_balance.night_length = 5.0
	_balance.dawn_length = 1.0
	_balance.nights_to_win = 3
	GameState.balance = _balance
	GameState.set_process(false)
	GameState.start_run()
	watch_signals(GameState)


func after_each() -> void:
	GameState.stop()
	GameState.balance = GameState.BALANCE
	GameState.set_process(true)


func test_a_run_starts_on_the_morning_of_day_one() -> void:
	assert_eq(GameState.phase, GameState.Phase.DAY)
	assert_eq(GameState.day, 1)
	assert_eq(GameState.time_left, 10.0)
	assert_true(GameState.is_running())


func test_day_turns_to_dusk_then_night_then_dawn_then_the_next_day() -> void:
	GameState.advance(10.0)
	assert_eq(GameState.phase, GameState.Phase.DUSK)
	GameState.advance(2.0)
	assert_eq(GameState.phase, GameState.Phase.NIGHT)
	assert_signal_emitted_with_parameters(GameState, "night_started", [1])
	GameState.advance(5.0)
	assert_eq(GameState.phase, GameState.Phase.DAWN)
	GameState.advance(1.0)
	assert_eq(GameState.phase, GameState.Phase.DAY)
	assert_eq(GameState.day, 2)
	assert_signal_emitted_with_parameters(GameState, "day_started", [2])


func test_surviving_the_third_night_wins() -> void:
	GameState.advance(17.9)
	assert_eq(GameState.day, 1, "still the first night")
	GameState.advance(18.0)
	GameState.advance(17.0)
	assert_eq(GameState.day, 3)
	assert_eq(GameState.phase, GameState.Phase.NIGHT)
	GameState.advance(0.2)
	assert_eq(GameState.phase, GameState.Phase.WON)
	assert_signal_emit_count(GameState, "run_won", 1)
	assert_false(GameState.is_running())
	GameState.advance(100.0)
	assert_eq(GameState.phase, GameState.Phase.WON, "the clock stays stopped")


func test_dying_loses_the_run_once() -> void:
	GameState.player_died()
	GameState.player_died()
	assert_eq(GameState.phase, GameState.Phase.LOST)
	assert_signal_emit_count(GameState, "run_lost", 1)


func test_a_long_frame_does_not_lose_time() -> void:
	GameState.advance(11.5)
	assert_eq(GameState.phase, GameState.Phase.DUSK)
	assert_almost_eq(GameState.time_left, 0.5, 0.001, "the extra 1.5 seconds count against dusk")


func test_progress_runs_from_zero_to_one() -> void:
	assert_eq(GameState.progress(), 0.0)
	GameState.advance(5.0)
	assert_almost_eq(GameState.progress(), 0.5, 0.001)


func test_the_shipped_balance_matches_the_plan() -> void:
	var shipped: Balance = GameState.BALANCE
	assert_eq(shipped.day_length, 180.0, "about 3 minutes of day")
	assert_eq(shipped.dusk_length, 20.0, "20 seconds of warning")
	assert_eq(shipped.night_length, 120.0, "about 2 minutes of night")
	assert_eq(shipped.nights_to_win, 3)


func test_nights_get_bigger_and_loot_lists_repeat_their_last_entry() -> void:
	assert_eq(_balance.night_budget(1), 25)
	assert_eq(_balance.night_budget(3), 55)
	var list: Array[int] = [5, 6, 7]
	assert_eq(Balance.for_day(list, 1), 5)
	assert_eq(Balance.for_day(list, 3), 7)
	assert_eq(Balance.for_day(list, 9), 7)
	var empty: Array[int] = []
	assert_eq(Balance.for_day(empty, 1), 0)
