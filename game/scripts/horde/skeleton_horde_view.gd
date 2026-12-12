class_name SkeletonHordeView
extends Node3D
## Draws the horde as modular characters the costly way: one ModularCharacter (its
## own skeleton, parts and animation player) for every zombie in the pool. It exists
## so that its frame rate can be measured against ModularHordeView's, which draws the
## same zombies in batches (the owner's phone: 36 to 45 frames per second this way).

## A zombie walking at this speed plays the shamble at its normal rate.
@export_range(0.1, 10.0, 0.1, "suffix:m/s") var reference_speed: float = 1.6
@export_range(0.0, 2.0, 0.05) var idle_rate: float = 0.35
## The first zombie's seed; zombie n gets this plus n.
@export var first_seed: int = 100

var horde: HordeManager
var characters: Array[ModularCharacter] = []

var _was_alive: PackedByteArray = PackedByteArray()
var _striking: PackedByteArray = PackedByteArray()
var _attack_length: float = 0.7


## Call once, after the horde has been set up. Builds the whole pool, hidden.
func setup(the_horde: HordeManager) -> void:
	horde = the_horde
	_was_alive.resize(horde.pool_size)
	_striking.resize(horde.pool_size)
	_attack_length = PoseAnimations.library().get_animation("zombie_attack").length
	var names: PackedStringArray = CharacterGenerator.archetypes()
	for index: int in horde.pool_size:
		var character: ModularCharacter = ModularCharacter.new()
		character.name = "Zombie%d" % index
		character.visible = false
		add_child(character)
		character.build(CharacterGenerator.generate(names[index % names.size()], first_seed + index, true))
		characters.append(character)


func _physics_process(_delta: float) -> void:
	if horde == null or not visible:
		return
	for index: int in horde.pool_size:
		var character: ModularCharacter = characters[index]
		var lives: bool = horde.alive[index] == 1
		if not lives:
			if _was_alive[index] == 1:
				character.visible = false
				character.player.stop()
				_was_alive[index] = 0
			continue
		var velocity: Vector3 = horde.velocities[index]
		character.position = horde.positions[index]
		if velocity.length() > 0.2:
			character.rotation.y = atan2(velocity.x, velocity.z)
		if _was_alive[index] == 0:
			# A zombie that just woke up must not glide in from where the last one died.
			character.visible = true
			character.reset_physics_interpolation()
			_was_alive[index] = 1
			_striking[index] = 0
			character.play("zombie_shamble_loop")
		var strikes: bool = horde.since_attack[index] < _attack_length
		if strikes and _striking[index] == 0:
			character.play("zombie_attack")
		elif not strikes and _striking[index] == 1:
			character.play("zombie_shamble_loop")
		_striking[index] = 1 if strikes else 0
		if not strikes:
			character.player.speed_scale = maxf(velocity.length() / reference_speed, idle_rate)
		else:
			character.player.speed_scale = 1.0
