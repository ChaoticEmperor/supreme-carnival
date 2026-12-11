class_name Inventory
extends Node
## What the player carries besides ammunition: medkits and story notes.

signal changed

var medkits: int = 0
var notes: int = 0
var max_medkits: int = 5


## Adds a medkit. Returns false, and takes nothing, if the player carries the maximum.
func add_medkit() -> bool:
	if medkits >= max_medkits:
		return false
	medkits += 1
	changed.emit()
	return true


func add_note() -> void:
	notes += 1
	changed.emit()


## Uses one medkit on `health`. Returns false if there is none, or nothing to heal.
func use_medkit(health: HealthComponent, amount: float) -> bool:
	if medkits <= 0 or health == null or health.is_dead() or health.health >= health.max_health:
		return false
	medkits -= 1
	health.heal(amount)
	changed.emit()
	return true
