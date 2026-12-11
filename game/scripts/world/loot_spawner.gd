class_name LootSpawner
extends Node3D
## Places the day's pickups on free ground and hands what is collected to the player.

signal pickup_collected(kind: Pickup.Kind)

## Pickups are never placed this close to the map edge.
@export_range(0.0, 50.0, 0.5, "suffix:m") var edge_margin: float = 4.0
## Nor this close to each other.
@export_range(0.0, 50.0, 0.5, "suffix:m") var spacing: float = 5.0

var field: FlowField
var player: Player
var balance: Balance
var world_size: float = 100.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(the_field: FlowField, the_player: Player, the_balance: Balance, size_of_world: float) -> void:
	field = the_field
	player = the_player
	balance = the_balance
	world_size = size_of_world


## Puts out the pickups for `day`. Uncollected ones from earlier days stay.
func place_for_day(day: int) -> void:
	if balance.pistol_enabled:
		for i: int in Balance.for_day(balance.ammo_boxes_per_day, day):
			place(Pickup.Kind.AMMO)
	for i: int in Balance.for_day(balance.medkits_per_day, day):
		place(Pickup.Kind.MEDKIT)
	for i: int in Balance.for_day(balance.notes_per_day, day):
		place(Pickup.Kind.NOTE)


## Places one pickup on a free spot. Returns it, or null if no spot was found.
func place(kind: Pickup.Kind) -> Pickup:
	var half: float = world_size / 2.0 - edge_margin
	for attempt: int in 40:
		var spot: Vector3 = Vector3(_rng.randf_range(-half, half), 0.0, _rng.randf_range(-half, half))
		if field.is_blocked_at(spot) or _too_close(spot):
			continue
		var pickup: Pickup = Pickup.new()
		pickup.kind = kind
		pickup.position = spot
		pickup.collected.connect(_on_collected)
		add_child(pickup)
		return pickup
	return null


func pickups_left() -> int:
	return get_children().filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size()


func _too_close(spot: Vector3) -> bool:
	for node: Node in get_children():
		if (node as Node3D).position.distance_to(spot) < spacing:
			return true
	return player.global_position.distance_to(spot) < spacing


func _on_collected(pickup: Pickup) -> void:
	match pickup.kind:
		Pickup.Kind.AMMO:
			player.combat.pistol.magazine.add_reserve(balance.rounds_per_ammo_box)
		Pickup.Kind.MEDKIT:
			# A full bag leaves the medkit on the ground for later.
			if not player.inventory.add_medkit():
				return
		Pickup.Kind.NOTE:
			player.inventory.add_note()
	pickup_collected.emit(pickup.kind)
	pickup.queue_free()
