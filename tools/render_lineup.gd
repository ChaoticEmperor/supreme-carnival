extends SceneTree
## Draws the line-up of modular characters for the catalogue: the current box zombie
## first, then one villager of every archetype (top row, standing), and below them
## the same archetypes as zombies with other seeds, mid-shamble. Run through
## tools/build_assets.sh:   godot --path game -s tools/render_lineup.gd -- <out.png>
## It needs a screen (or a virtual one, xvfb-run).

const OLD_ZOMBIE: String = "res://assets/models/chr_zombie_base.glb"
const SPACING: float = 1.15

var _frames: int = 0
var _out: String = ""
## The characters to pose, and the moment of the shamble each one is held at.
var _posed: Dictionary[ModularCharacter, float] = {}


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	process_frame.connect(_on_frame)
	root.size = Vector2i(1600, 900)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.91, 0.92, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	sun.light_energy = 0.7
	root.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.6
	camera.position = Vector3(0.0, 0.0, 20.0)
	root.add_child(camera)
	var names: PackedStringArray = CharacterGenerator.archetypes()
	var columns: int = names.size() + 1
	# A little turned and seen from slightly above, as in the game.
	var turn: Basis = Basis(Vector3.RIGHT, deg_to_rad(18.0)) * Basis(Vector3.UP, deg_to_rad(-28.0))
	for row: int in 2:
		var y: float = 0.25 if row == 0 else -2.05
		var old: Node3D = (load(OLD_ZOMBIE) as PackedScene).instantiate() as Node3D
		old.transform = Transform3D(turn, Vector3(_x(0, columns), y, 0.0))
		root.add_child(old)
		for index: int in names.size():
			var character: ModularCharacter = ModularCharacter.new()
			root.add_child(character)
			character.build(CharacterGenerator.generate(names[index], 1 + row * 4, row == 1))
			character.transform = Transform3D(turn, Vector3(_x(index + 1, columns), y, 0.0))
			if row == 1:
				_posed[character] = 0.15 * float(index)


func _x(column: int, columns: int) -> float:
	return (float(column) - float(columns - 1) / 2.0) * SPACING


## Counted on the tree's own frame signal, so that the skeletons are processed as in the game.
func _on_frame() -> void:
	_frames += 1
	if _frames == 2:
		# Posed once the tree is running; a pose set before the first frame does not reach the parts.
		for character: ModularCharacter in _posed:
			character.hold("zombie_shamble_loop", _posed[character])
	if _frames < 8:
		return
	var saved: Error = root.get_texture().get_image().save_png(_out)
	print("line-up %s: %s" % [_out, error_string(saved)])
	quit()
