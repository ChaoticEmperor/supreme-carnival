extends GutTest
## Tests for a whole play-through of the arena (run_director.gd) and its displays.

const SCENE_PATH: String = "res://scenes/maps/test_arena.tscn"

var _arena: Node3D
var _director: RunDirector
var _hud: Hud
var _player: Player
var _horde: HordeManager
var _readout: DebugReadout
var _loot: LootSpawner


func before_each() -> void:
	GameState.set_process(false)
	_arena = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(_arena)
	_director = _arena.get("director") as RunDirector
	_director.restart_delay = 0.0
	_hud = _arena.get("hud") as Hud
	_player = _arena.get("player") as Player
	_horde = _arena.get("horde") as HordeManager
	_readout = _arena.get("readout") as DebugReadout
	_loot = _arena.get("loot") as LootSpawner
	(_arena.get("waves") as WaveDirector).spawn_interval = 0.02


func after_each() -> void:
	GameState.set_process(true)


func test_the_run_starts_with_a_quiet_day_and_loot() -> void:
	assert_eq(GameState.phase, GameState.Phase.DAY)
	assert_eq(_hud.message_text(), "DAY 1")
	assert_eq(_loot.pickups_left(), 4, "day one's medkits and notes are out (no ammunition without the pistol)")
	await wait_physics_frames(3)
	assert_eq(_hud.clock_text(), "DAY 1  3:00")
	assert_eq(_hud.items_text(), "MEDKITS 1   NOTES 0")
	assert_eq(_hud.ammo_text(), "", "no ammunition line without the pistol")
	assert_eq(_horde.alive_count(), 0, "no zombies by day")


func test_the_horde_comes_at_night_and_burns_off_at_dawn() -> void:
	GameState.advance(180.0)
	assert_eq(_hud.message_text(), "DUSK: GET READY")
	GameState.advance(20.0)
	assert_eq(_hud.message_text(), "NIGHT 1")
	_player.health.invulnerable = true
	await wait_seconds(1.0)
	assert_eq(_horde.alive_count(), 25, "the first night's horde")
	GameState.advance(120.0)
	assert_eq(GameState.phase, GameState.Phase.DAWN)
	assert_eq(_horde.alive_count(), 0, "sunrise burned them off")
	GameState.advance(5.0)
	assert_eq(_hud.message_text(), "DAY 2")
	assert_eq(_loot.pickups_left(), 4 + 4, "day two's loot was added")


func test_surviving_three_nights_wins() -> void:
	_player.health.invulnerable = true
	GameState.advance(3.0 * 325.0 - 5.1)
	assert_eq(GameState.phase, GameState.Phase.NIGHT)
	assert_eq(GameState.day, 3)
	GameState.advance(0.2)
	assert_eq(_hud.message_text(), "YOU SURVIVED")


func test_dying_loses() -> void:
	_player.health.take_damage(1000.0)
	assert_eq(GameState.phase, GameState.Phase.LOST)
	assert_eq(_hud.message_text(), "YOU DIED")
	await wait_physics_frames(2)
	assert_eq(_hud.health_text(), "HEALTH 0 / 100")


func test_soak_test_keeps_fifty_alive_and_stops_the_clock() -> void:
	_readout.set_soak(true)
	assert_eq(_readout.button_text(), "SOAK TEST: ON")
	await wait_seconds(1.0)
	assert_eq(_horde.alive_count(), 50)
	assert_string_contains(_readout.text(), "ZOMBIES 50")
	assert_eq(_player.health.take_damage(30.0), 0.0, "the player cannot be hurt during the test")
	assert_false(GameState.is_processing(), "the day does not run out")
	_readout.set_soak(false)
	assert_eq(_player.health.take_damage(30.0), 30.0)


func test_display_shows_which_build_is_running() -> void:
	assert_eq(_hud.build_text(), BuildInfo.LABEL)
	assert_string_starts_with(BuildInfo.LABEL, "build ")


func test_leaving_the_arena_stops_the_clock() -> void:
	_arena.free()
	assert_eq(GameState.phase, GameState.Phase.IDLE)
