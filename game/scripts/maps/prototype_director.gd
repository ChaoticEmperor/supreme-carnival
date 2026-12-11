class_name PrototypeDirector
extends Node
## Runs the combat prototype: keeps one zombie in the arena, keeps the display
## up to date, and restarts the arena after the player dies.
## The horde manager and the day and night loop replace this later (groups 1.3, 1.4).

signal zombie_spawned(zombie: Zombie)

const ZOMBIE_SCENE: PackedScene = preload("res://scenes/zombie/zombie.tscn")

## How far from the player a new zombie appears.
@export_range(3.0, 60.0, 0.5, "suffix:m") var spawn_distance: float = 14.0
## Wait between a zombie's death and the next one.
@export_range(0.0, 30.0, 0.1, "suffix:s") var respawn_delay: float = 1.5
## Wait between the player's death and the restart. Zero means no restart.
@export_range(0.0, 30.0, 0.1, "suffix:s") var restart_delay: float = 3.0
## New zombies stay this far inside the arena walls.
@export_range(0.0, 200.0, 0.5, "suffix:m") var spawn_limit: float = 46.0

var player: Player
var hud: Hud
var kills: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Call once, after the player and the display are in the scene.
func start(the_player: Player, the_hud: Hud) -> void:
	player = the_player
	hud = the_hud
	player.health.damaged.connect(func(_amount: float, _left: float) -> void: _show_health())
	player.health.healed.connect(func(_amount: float, _now: float) -> void: _show_health())
	player.died.connect(_on_player_died)
	var magazine: Magazine = player.combat.pistol.magazine
	magazine.changed.connect(_show_ammo)
	magazine.reload_started.connect(_show_ammo)
	_show_health()
	_show_ammo()
	spawn_zombie()


func spawn_zombie() -> Zombie:
	var angle: float = _rng.randf_range(0.0, TAU)
	var spot: Vector3 = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * spawn_distance
	spot.x = clampf(spot.x, -spawn_limit, spawn_limit)
	spot.z = clampf(spot.z, -spawn_limit, spawn_limit)
	var zombie: Zombie = ZOMBIE_SCENE.instantiate() as Zombie
	zombie.target = player
	zombie.position = Vector3(spot.x, 0.5, spot.z)
	zombie.died.connect(_on_zombie_died)
	get_parent().add_child(zombie)
	zombie_spawned.emit(zombie)
	return zombie


func _show_health() -> void:
	hud.set_health(player.health.health, player.health.max_health)


func _show_ammo() -> void:
	var magazine: Magazine = player.combat.pistol.magazine
	hud.set_ammo(magazine.rounds, magazine.reserve, magazine.is_reloading())


func _on_zombie_died(_zombie: Zombie) -> void:
	kills += 1
	if player.is_dead():
		return
	await get_tree().create_timer(respawn_delay).timeout
	if is_inside_tree() and not player.is_dead():
		spawn_zombie()


func _on_player_died() -> void:
	hud.show_message(tr("YOU DIED"))
	if restart_delay <= 0.0:
		return
	await get_tree().create_timer(restart_delay).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()
