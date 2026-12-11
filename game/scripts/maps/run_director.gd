class_name RunDirector
extends Node
## Runs one play-through of the arena: it listens to GameState and tells the
## horde, the loot, and the display what to do in each phase. It also runs the
## soak test and restarts the arena after a win or a loss.

## Wait between the end of a run and the restart. Zero means no restart.
@export_range(0.0, 30.0, 0.1, "suffix:s") var restart_delay: float = 5.0
## How long a big message such as "NIGHT 2" stays on screen.
@export_range(0.0, 10.0, 0.1, "suffix:s") var message_time: float = 2.5
## The soak test keeps this many zombies alive and makes the player unhurtable.
@export_range(1, 500, 1) var soak_zombies: int = 50

var player: Player
var hud: Hud
var horde: HordeManager
var waves: WaveDirector
var readout: DebugReadout
var loot: LootSpawner
var kills: int = 0
var soak_on: bool = false

var _message_left: float = 0.0


## Call once, after everything is in the scene. Starts the run.
func start(
	the_player: Player, the_hud: Hud, the_horde: HordeManager, the_waves: WaveDirector,
	the_readout: DebugReadout, the_loot: LootSpawner
) -> void:
	player = the_player
	hud = the_hud
	horde = the_horde
	waves = the_waves
	readout = the_readout
	loot = the_loot
	var balance: Balance = GameState.balance
	waves.base_budget = balance.night_budget_base
	waves.budget_growth = balance.night_budget_growth
	waves.spawn_interval = balance.night_spawn_interval
	player.inventory.max_medkits = balance.max_medkits
	player.inventory.medkits = balance.starting_medkits
	player.combat.heal_amount = balance.medkit_heal
	player.combat.pistol.magazine.reserve = balance.starting_spare_rounds
	player.combat.pistol_enabled = balance.pistol_enabled
	player.died.connect(GameState.player_died)
	horde.zombie_died.connect(func(_index: int, _at: Vector3) -> void: kills += 1)
	horde.count_changed.connect(func(alive: int) -> void: readout.zombies_alive = alive)
	readout.soak_toggled.connect(set_soak)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.day_started.connect(loot.place_for_day)
	GameState.start_run()


func _exit_tree() -> void:
	GameState.phase_changed.disconnect(_on_phase_changed)
	GameState.day_started.disconnect(loot.place_for_day)
	GameState.stop()


## Soak test on: the clock stops, a fixed crowd is kept up, the player cannot be hurt.
func set_soak(on: bool) -> void:
	soak_on = on
	player.health.invulnerable = on
	GameState.set_process(not on)
	if on:
		waves.stop()


func _physics_process(delta: float) -> void:
	_show_status()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0 and GameState.is_running():
			hud.show_message("")
	if soak_on:
		# Two a step at most, so the crowd fills up without a hitch.
		for i: int in 2:
			if horde.alive_count() >= mini(soak_zombies, horde.pool_size) or waves.spawn_zombie() < 0:
				break


func _show_status() -> void:
	var magazine: Magazine = player.combat.pistol.magazine
	hud.set_health(player.health.health, player.health.max_health)
	if player.combat.pistol_enabled:
		hud.set_ammo(magazine.rounds, magazine.reserve, magazine.is_reloading())
	else:
		hud.hide_ammo()
	hud.set_items(player.inventory.medkits, player.inventory.notes)
	hud.set_clock(GameState.phase, GameState.day, GameState.time_left)


func _announce(text: String) -> void:
	hud.show_message(text)
	_message_left = message_time


func _on_phase_changed(phase: GameState.Phase) -> void:
	match phase:
		GameState.Phase.DAY:
			_announce(tr("DAY %d") % GameState.day)
		GameState.Phase.DUSK:
			_announce(tr("DUSK: GET READY"))
		GameState.Phase.NIGHT:
			_announce(tr("NIGHT %d") % GameState.day)
			waves.start_wave(GameState.day)
		GameState.Phase.DAWN:
			_announce(tr("DAWN"))
			waves.stop()
			horde.kill_all()
		GameState.Phase.WON:
			waves.stop()
			horde.kill_all()
			_end_run(tr("YOU SURVIVED"))
		GameState.Phase.LOST:
			_end_run(tr("YOU DIED"))


func _end_run(text: String) -> void:
	hud.show_message(text)
	_message_left = 0.0
	if restart_delay <= 0.0:
		return
	await get_tree().create_timer(restart_delay).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()
