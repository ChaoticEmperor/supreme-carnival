extends GutTest
## Tests for the arena's director and display (prototype_director.gd, hud.gd).

const SCENE_PATH: String = "res://scenes/maps/test_arena.tscn"

var _arena: Node3D
var _director: PrototypeDirector
var _hud: Hud
var _player: Player


func before_each() -> void:
	_arena = (load(SCENE_PATH) as PackedScene).instantiate() as Node3D
	add_child_autofree(_arena)
	_director = _arena.get("director") as PrototypeDirector
	_director.restart_delay = 0.0
	_director.respawn_delay = 0.05
	_hud = _arena.get("hud") as Hud
	_player = _arena.get("player") as Player


func _zombies() -> Array[Node]:
	return _arena.get_children().filter(func(node: Node) -> bool: return node is Zombie and not node.is_queued_for_deletion())


func test_one_zombie_is_in_the_arena_and_hunts_the_player() -> void:
	var zombies: Array[Node] = _zombies()
	assert_eq(zombies.size(), 1)
	assert_eq((zombies[0] as Zombie).target, _player)
	assert_almost_eq(zombies[0].global_position.distance_to(_player.global_position), _director.spawn_distance, 1.0)


func test_a_new_zombie_comes_after_a_kill() -> void:
	var first: Zombie = _zombies()[0] as Zombie
	first.health.take_damage(1000.0)
	await wait_seconds(0.3)
	assert_eq(_director.kills, 1)
	var zombies: Array[Node] = _zombies()
	assert_eq(zombies.size(), 1, "a new zombie replaced it")
	assert_ne(zombies[0], first)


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
	assert_eq(_hud.message_text(), "")
	_player.health.take_damage(1000.0)
	assert_eq(_hud.message_text(), "YOU DIED")
	assert_eq(_hud.health_text(), "HEALTH 0 / 100")


func test_display_shows_which_build_is_running() -> void:
	assert_eq(_hud.build_text(), BuildInfo.LABEL)
	assert_string_starts_with(BuildInfo.LABEL, "build ")
