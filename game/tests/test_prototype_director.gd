extends GutTest
## Tests for the arena's director and displays (prototype_director.gd, hud.gd, debug_readout.gd).

const SCENE_PATH: String = "res://scenes/maps/test_arena.tscn"

var _arena: Node3D
var _director: PrototypeDirector
var _hud: Hud
var _player: Player
var _horde: HordeManager
var _waves: WaveDirector
var _readout: DebugReadout


func before_each() -> void:
	_arena = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(_arena)
	_director = _arena.get("director") as PrototypeDirector
	_director.restart_delay = 0.0
	_director.next_wave_delay = 0.05
	_hud = _arena.get("hud") as Hud
	_player = _arena.get("player") as Player
	_horde = _arena.get("horde") as HordeManager
	_waves = _arena.get("waves") as WaveDirector
	_readout = _arena.get("readout") as DebugReadout
	_waves.spawn_interval = 0.05


func _kill_everything() -> void:
	for index: int in _horde.pool_size:
		_horde.damage(index, 100000.0)


func test_the_first_wave_starts_at_once() -> void:
	assert_eq(_waves.wave, 1)
	assert_eq(_hud.message_text(), "WAVE 1")
	await wait_seconds(1.0)
	assert_eq(_horde.alive_count(), _waves.base_budget, "the whole first wave has arrived")
	assert_string_contains(_readout.text(), "ZOMBIES %d" % _waves.base_budget)


func test_a_bigger_wave_follows_a_cleared_one() -> void:
	await wait_seconds(1.0)
	_kill_everything()
	assert_eq(_director.kills, _waves.base_budget)
	await wait_seconds(1.5)
	assert_eq(_waves.wave, 2)
	assert_eq(_horde.alive_count(), _waves.base_budget + _waves.budget_growth)


func test_soak_test_keeps_fifty_alive_and_the_player_safe() -> void:
	_readout.set_soak(true)
	assert_eq(_readout.button_text(), "SOAK TEST: ON")
	await wait_seconds(1.0)
	assert_eq(_horde.alive_count(), 50)
	_horde.damage(_horde.alive.find(1), 100000.0)
	await wait_physics_frames(3)
	assert_eq(_horde.alive_count(), 50, "a dead zombie is replaced")
	assert_eq(_player.health.take_damage(30.0), 0.0, "the player cannot be hurt during the test")
	_readout.set_soak(false)
	assert_eq(_player.health.take_damage(30.0), 30.0, "and can be again afterwards")


func test_display_shows_health_and_ammo() -> void:
	assert_eq(_hud.health_text(), "HEALTH 100 / 100")
	assert_eq(_hud.ammo_text(), "AMMO 12 / 48")
	_player.health.take_damage(30.0)
	assert_eq(_hud.health_text(), "HEALTH 70 / 100")
	_player.combat.pistol.fire(Vector3.UP, _player)
	assert_eq(_hud.ammo_text(), "AMMO 11 / 48")
	_player.combat.pistol.reload()
	assert_string_contains(_hud.ammo_text(), "RELOADING")


func test_display_says_when_the_player_died() -> void:
	_player.health.take_damage(1000.0)
	assert_eq(_hud.message_text(), "YOU DIED")
	assert_eq(_hud.health_text(), "HEALTH 0 / 100")


func test_display_shows_which_build_is_running() -> void:
	assert_eq(_hud.build_text(), BuildInfo.LABEL)
	assert_string_starts_with(BuildInfo.LABEL, "build ")


func test_the_readout_shows_frame_numbers() -> void:
	_readout.zombies_alive = 7
	_readout.show_numbers(59.6, 16.78)
	assert_eq(_readout.text(), "FPS 60  (16.8 ms)\nZOMBIES 7")
