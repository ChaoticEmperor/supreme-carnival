extends Node
## The state of one run (autoload "GameState"): which phase it is, which day,
## how much time is left, and whether the run was won or lost.
## It only keeps time and announces changes; others react to its signals.

signal phase_changed(phase: Phase)
signal day_started(day: int)
signal night_started(night: int)
signal run_won
signal run_lost

enum Phase { IDLE, DAY, DUSK, NIGHT, DAWN, WON, LOST }

const BALANCE: Balance = preload("res://assets/balance.tres")

var balance: Balance = BALANCE
var phase: Phase = Phase.IDLE
## The day now running, counted from 1. A night has the number of its day.
var day: int = 0
var time_left: float = 0.0
var notes_found: int = 0


func _process(delta: float) -> void:
	advance(delta)


## Starts a new run at the morning of day 1.
func start_run() -> void:
	day = 1
	notes_found = 0
	_enter(Phase.DAY)
	day_started.emit(day)


## Stops the clock without a win or a loss (leaving a level, tests).
func stop() -> void:
	phase = Phase.IDLE
	time_left = 0.0


func is_running() -> bool:
	return phase in [Phase.DAY, Phase.DUSK, Phase.NIGHT, Phase.DAWN]


## Moves the clock on. Called every frame; tests call it with any amount of time.
func advance(delta: float) -> void:
	if not is_running():
		return
	time_left -= delta
	while time_left <= 0.0 and is_running():
		var overshoot: float = -time_left
		_next_phase()
		time_left -= overshoot


## The player died: the run is lost.
func player_died() -> void:
	if is_running():
		_enter(Phase.LOST)
		run_lost.emit()


func phase_length(of_phase: Phase) -> float:
	match of_phase:
		Phase.DAY:
			return balance.day_length
		Phase.DUSK:
			return balance.dusk_length
		Phase.NIGHT:
			return balance.night_length
		Phase.DAWN:
			return balance.dawn_length
	return 0.0


## How far through the current phase the run is, from 0 to 1.
func progress() -> float:
	var length: float = phase_length(phase)
	return clampf(1.0 - time_left / length, 0.0, 1.0) if length > 0.0 else 0.0


func _next_phase() -> void:
	match phase:
		Phase.DAY:
			_enter(Phase.DUSK)
		Phase.DUSK:
			_enter(Phase.NIGHT)
			night_started.emit(day)
		Phase.NIGHT:
			if day >= balance.nights_to_win:
				_enter(Phase.WON)
				run_won.emit()
			else:
				_enter(Phase.DAWN)
		Phase.DAWN:
			day += 1
			_enter(Phase.DAY)
			day_started.emit(day)


func _enter(new_phase: Phase) -> void:
	phase = new_phase
	time_left = phase_length(new_phase)
	phase_changed.emit(new_phase)
