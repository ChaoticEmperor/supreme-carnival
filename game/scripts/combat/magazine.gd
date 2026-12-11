class_name Magazine
extends RefCounted
## The ammunition of one gun: rounds in the magazine, spare rounds, and reloading.
## Pure bookkeeping with no nodes, so it can be tested without a scene.

signal changed
signal reload_started
signal reload_finished

var magazine_size: int
var rounds: int
var reserve: int
var reload_time: float

var _reload_left: float = 0.0


func _init(size: int = 12, spare: int = 48, seconds_to_reload: float = 1.4) -> void:
	magazine_size = size
	rounds = size
	reserve = spare
	reload_time = seconds_to_reload


func is_reloading() -> bool:
	return _reload_left > 0.0


func can_fire() -> bool:
	return rounds > 0 and not is_reloading()


## Uses one round. Returns false, and changes nothing, if the gun cannot fire.
func fire() -> bool:
	if not can_fire():
		return false
	rounds -= 1
	changed.emit()
	return true


func can_reload() -> bool:
	return not is_reloading() and rounds < magazine_size and reserve > 0


## Starts a reload. Returns false if one is running, the magazine is full, or no spares are left.
func start_reload() -> bool:
	if not can_reload():
		return false
	_reload_left = reload_time
	reload_started.emit()
	return true


## Call every frame. Finishes the reload when its time is up.
func update(delta: float) -> void:
	if not is_reloading():
		return
	_reload_left -= delta
	if _reload_left <= 0.0:
		_reload_left = 0.0
		var moved: int = mini(magazine_size - rounds, reserve)
		rounds += moved
		reserve -= moved
		reload_finished.emit()
		changed.emit()


## Adds spare rounds (an ammo pickup).
func add_reserve(amount: int) -> void:
	if amount <= 0:
		return
	reserve += amount
	changed.emit()
