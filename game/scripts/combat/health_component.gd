class_name HealthComponent
extends Node
## Health for anything that can be hurt. Shared by the player and the zombies.
##
## Add it as a child named "Health". Others find it with HealthComponent.of(node).

## Sent after every hit that took health away. `amount` is what was really lost.
signal damaged(amount: float, health_left: float)
## Sent after health was given back.
signal healed(amount: float, health_now: float)
## Sent once, when health reaches zero.
signal died

const NODE_NAME: StringName = &"Health"

@export_range(1.0, 1000.0, 1.0) var max_health: float = 100.0
## While true nothing can hurt this. Used by the soak test.
@export var invulnerable: bool = false

var health: float = 0.0


func _init() -> void:
	name = NODE_NAME


func _ready() -> void:
	health = max_health


## The health component of a node, or null if it has none.
static func of(node: Node) -> HealthComponent:
	if node == null:
		return null
	return node.get_node_or_null(NodePath(NODE_NAME)) as HealthComponent


func is_dead() -> bool:
	return health <= 0.0


## Takes health away. Returns how much was really lost. The dead cannot be hurt again.
func take_damage(amount: float) -> float:
	if amount <= 0.0 or is_dead() or invulnerable:
		return 0.0
	var lost: float = minf(amount, health)
	health -= lost
	damaged.emit(lost, health)
	if is_dead():
		died.emit()
	return lost


## Gives health back, up to the maximum. Returns how much was really given. The dead stay dead.
func heal(amount: float) -> float:
	if amount <= 0.0 or is_dead():
		return 0.0
	var given: float = minf(amount, max_health - health)
	health += given
	if given > 0.0:
		healed.emit(given, health)
	return given
