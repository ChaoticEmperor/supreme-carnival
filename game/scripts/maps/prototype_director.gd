class_name PrototypeDirector
extends Node
## Runs the prototype: sends wave after wave, keeps the display up to date,
## restarts the arena after the player dies, and runs the soak test.
## The day and night loop replaces the endless waves later (group 1.4).

## Pause between a cleared wave and the next one.
@export_range(0.0, 60.0, 0.5, "suffix:s") var next_wave_delay: float = 4.0
## Wait between the player's death and the restart. Zero means no restart.
@export_range(0.0, 30.0, 0.1, "suffix:s") var restart_delay: float = 3.0
## How long "WAVE 3" stays on screen.
@export_range(0.0, 10.0, 0.1, "suffix:s") var message_time: float = 2.0
## The soak test keeps this many zombies alive and makes the player unhurtable.
@export_range(1, 500, 1) var soak_zombies: int = 50

var player: Player
var hud: Hud
var horde: HordeManager
var waves: WaveDirector
var readout: DebugReadout
var kills: int = 0
var soak_on: bool = false

var _last_wave: int = 0


## Call once, after everything is in the scene.
func start(
	the_player: Player, the_hud: Hud, the_horde: HordeManager, the_waves: WaveDirector, the_readout: DebugReadout
) -> void:
	player = the_player
	hud = the_hud
	horde = the_horde
	waves = the_waves
	readout = the_readout
	player.health.damaged.connect(func(_amount: float, _left: float) -> void: _show_health())
	player.health.healed.connect(func(_amount: float, _now: float) -> void: _show_health())
	player.died.connect(_on_player_died)
	var magazine: Magazine = player.combat.pistol.magazine
	magazine.changed.connect(_show_ammo)
	magazine.reload_started.connect(_show_ammo)
	horde.zombie_died.connect(func(_index: int, _at: Vector3) -> void: kills += 1)
	horde.count_changed.connect(func(alive: int) -> void: readout.zombies_alive = alive)
	waves.wave_started.connect(_on_wave_started)
	waves.wave_cleared.connect(_on_wave_cleared)
	readout.soak_toggled.connect(set_soak)
	_show_health()
	_show_ammo()
	waves.start_wave(1)


## Soak test on: no waves, a fixed crowd, and the player cannot be hurt.
func set_soak(on: bool) -> void:
	soak_on = on
	player.health.invulnerable = on
	if on:
		waves.stop()
	else:
		waves.start_wave(maxi(_last_wave, 1))


func _physics_process(_delta: float) -> void:
	if not soak_on or horde == null:
		return
	# Two a step at most, so the crowd fills up without a hitch.
	for i: int in 2:
		if horde.alive_count() >= mini(soak_zombies, horde.pool_size) or waves.spawn_at_edge() < 0:
			break


func _show_health() -> void:
	hud.set_health(player.health.health, player.health.max_health)


func _show_ammo() -> void:
	var magazine: Magazine = player.combat.pistol.magazine
	hud.set_ammo(magazine.rounds, magazine.reserve, magazine.is_reloading())


func _on_wave_started(number: int, _budget: int) -> void:
	_last_wave = number
	hud.show_message(tr("WAVE %d") % number)
	await get_tree().create_timer(message_time).timeout
	if is_inside_tree() and not player.is_dead():
		hud.show_message("")


func _on_wave_cleared(number: int) -> void:
	await get_tree().create_timer(next_wave_delay).timeout
	if is_inside_tree() and not player.is_dead() and not soak_on and not waves.is_wave_running():
		waves.start_wave(number + 1)


func _on_player_died() -> void:
	hud.show_message(tr("YOU DIED"))
	if restart_delay <= 0.0:
		return
	await get_tree().create_timer(restart_delay).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()
