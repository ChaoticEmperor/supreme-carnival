class_name Balance
extends Resource
## Every number that shapes a run: how long the phases last, how big the horde
## is each night, and what can be found each day. The game reads the copy saved
## as res://assets/balance.tres; change the numbers here or there to tune.

@export_group("Phases")
## Time to scavenge, in seconds.
@export_range(5.0, 1200.0, 1.0, "suffix:s") var day_length: float = 180.0
## Warning time before the night, in seconds.
@export_range(1.0, 300.0, 1.0, "suffix:s") var dusk_length: float = 20.0
@export_range(5.0, 1200.0, 1.0, "suffix:s") var night_length: float = 120.0
## Short pause at sunrise while the last zombies burn off.
@export_range(0.5, 60.0, 0.5, "suffix:s") var dawn_length: float = 5.0
## Surviving this many nights wins the run.
@export_range(1, 20, 1) var nights_to_win: int = 3

@export_group("Horde")
## Zombies sent on the first night.
@export_range(1, 500, 1) var night_budget_base: int = 25
## Extra zombies on every later night.
@export_range(0, 200, 1) var night_budget_growth: int = 15
## Seconds between two zombies appearing during a night.
@export_range(0.05, 30.0, 0.05, "suffix:s") var night_spawn_interval: float = 1.2

@export_group("Weapons")
## The pistol is switched off for now: the owner wants the axe only (11 December 2026).
## When off, no ammunition is placed and the display and buttons for it are hidden.
@export var pistol_enabled: bool = false

@export_group("Loot")
## Pickups placed at the start of each day. The last number is used for later days.
@export var ammo_boxes_per_day: Array[int] = [5, 6, 7]
@export var medkits_per_day: Array[int] = [2, 2, 3]
@export var notes_per_day: Array[int] = [2, 2, 1]
@export_range(1, 200, 1) var rounds_per_ammo_box: int = 12
## Spare rounds at the start of a run.
@export_range(0, 999, 1) var starting_spare_rounds: int = 24
@export_range(1.0, 1000.0, 1.0) var medkit_heal: float = 50.0
@export_range(0, 20, 1) var starting_medkits: int = 1
## The most medkits the player can carry.
@export_range(1, 50, 1) var max_medkits: int = 5


## The entry of a per-day list for day 1, 2, 3...; the last entry repeats.
static func for_day(per_day: Array[int], day: int) -> int:
	if per_day.is_empty():
		return 0
	return per_day[clampi(day - 1, 0, per_day.size() - 1)]


func night_budget(night: int) -> int:
	return night_budget_base + night_budget_growth * maxi(night - 1, 0)
