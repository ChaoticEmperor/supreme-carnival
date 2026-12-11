extends Node3D
## Grey test arena for the prototype: flat ground, walls, box obstacles, the
## player, the follow camera, the touch controls, the displays, the horde and
## the loot, the day and night light and the director that runs the play-through.
## Everything is built in code.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const FollowCameraScript: GDScript = preload("res://scripts/camera/follow_camera.gd")
const TouchControlsScript: GDScript = preload("res://scripts/ui/touch_controls.gd")
const HudScript: GDScript = preload("res://scripts/ui/hud.gd")
const DirectorScript: GDScript = preload("res://scripts/maps/run_director.gd")

## Length of each side of the square arena.
@export_range(10.0, 400.0, 1.0, "suffix:m") var arena_size: float = 100.0
@export_range(0.5, 10.0, 0.5, "suffix:m") var wall_height: float = 3.0
@export_range(0, 400, 1) var obstacle_count: int = 60
## No obstacle is placed this close to the middle, where the player starts.
@export_range(0.0, 50.0, 0.5, "suffix:m") var clear_radius: float = 6.0
@export var obstacle_min_size: Vector3 = Vector3(1.5, 1.0, 1.5)
@export var obstacle_max_size: Vector3 = Vector3(6.0, 3.0, 6.0)
## The same seed always gives the same arena.
@export var layout_seed: int = 20261211
@export var ground_colour: Color = Color(0.74, 0.69, 0.66)
@export var obstacle_colour: Color = Color(0.55, 0.55, 0.58)

var player: Player
var camera: FollowCamera
var touch_controls: TouchControls
var hud: Hud
var director: RunDirector
var loot: LootSpawner
var light: DayNightLight
var props: ArenaProps
var horde: HordeManager
var waves: WaveDirector
var readout: DebugReadout
var modular_view: ModularHordeView

var _obstacles: Array[AABB] = []


func _ready() -> void:
	light = DayNightLight.new()
	light.name = "Light"
	add_child(light)
	_add_box("Ground", Vector3(arena_size, 1.0, arena_size), Vector3(0.0, -0.5, 0.0), ground_colour)
	_build_walls()
	props = ArenaProps.new()
	props.name = "Props"
	add_child(props)
	_build_obstacles()
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	camera = FollowCameraScript.new()
	camera.name = "Camera"
	camera.target = player
	add_child(camera)
	camera.make_current()
	touch_controls = TouchControlsScript.new()
	touch_controls.name = "TouchControls"
	touch_controls.pistol_buttons = GameState.balance.pistol_enabled
	add_child(touch_controls)
	hud = HudScript.new()
	hud.name = "Hud"
	add_child(hud)
	_build_horde()
	director = DirectorScript.new()
	director.name = "Director"
	add_child(director)
	director.start(player, hud, horde, waves, readout, loot)


func _build_horde() -> void:
	horde = HordeManager.new()
	horde.name = "Horde"
	add_child(horde)
	horde.setup(arena_size, _obstacles, player)
	var view: HordeView = HordeView.new()
	view.name = "HordeView"
	add_child(view)
	view.setup(horde)
	waves = WaveDirector.new()
	waves.name = "Waves"
	add_child(waves)
	waves.setup(horde, arena_size)
	readout = DebugReadout.new()
	readout.name = "DebugReadout"
	add_child(readout)
	# The modular characters are built only when first asked for; then the two views swap.
	readout.models_toggled.connect(func(modular: bool) -> void:
		if modular and modular_view == null:
			modular_view = ModularHordeView.new()
			modular_view.name = "ModularHordeView"
			add_child(modular_view)
			modular_view.setup(horde)
		if modular_view != null:
			modular_view.visible = modular
		view.visible = not modular
		view.set_physics_process(not modular))
	loot = LootSpawner.new()
	loot.name = "Loot"
	add_child(loot)
	loot.setup(horde.field, player, GameState.balance, arena_size)


## Where the obstacles go: position (centre of the base) and size for each one.
static func obstacle_layout(
	count: int, arena: float, clear: float, min_size: Vector3, max_size: Vector3, seed_value: int
) -> Array[AABB]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var boxes: Array[AABB] = []
	var half: float = arena / 2.0
	var tries: int = 0
	while boxes.size() < count and tries < count * 20:
		tries += 1
		var size: Vector3 = Vector3(
			rng.randf_range(min_size.x, max_size.x),
			rng.randf_range(min_size.y, max_size.y),
			rng.randf_range(min_size.z, max_size.z)
		)
		var limit_x: float = half - size.x / 2.0 - 1.0
		var limit_z: float = half - size.z / 2.0 - 1.0
		var centre: Vector3 = Vector3(rng.randf_range(-limit_x, limit_x), 0.0, rng.randf_range(-limit_z, limit_z))
		if Vector2(centre.x, centre.z).length() < clear + maxf(size.x, size.z) / 2.0:
			continue
		boxes.append(AABB(centre - Vector3(size.x / 2.0, 0.0, size.z / 2.0), size))
	return boxes


func _build_walls() -> void:
	var half: float = arena_size / 2.0
	var long_side: Vector3 = Vector3(arena_size + 2.0, wall_height, 1.0)
	var short_side: Vector3 = Vector3(1.0, wall_height, arena_size)
	var y: float = wall_height / 2.0
	_add_box("WallNorth", long_side, Vector3(0.0, y, -half - 0.5), obstacle_colour)
	_add_box("WallSouth", long_side, Vector3(0.0, y, half + 0.5), obstacle_colour)
	_add_box("WallWest", short_side, Vector3(-half - 0.5, y, 0.0), obstacle_colour)
	_add_box("WallEast", short_side, Vector3(half + 0.5, y, 0.0), obstacle_colour)


func _build_obstacles() -> void:
	var boxes: Array[AABB] = obstacle_layout(
		obstacle_count, arena_size, clear_radius, obstacle_min_size, obstacle_max_size, layout_seed
	)
	_obstacles = props.footprints.duplicate()
	for index: int in boxes.size():
		var box: AABB = boxes[index]
		# A grey box gives way to a real model that stands in its place.
		if props.footprints.any(func(taken: AABB) -> bool: return taken.grow(1.5).intersects(box)):
			continue
		_obstacles.append(box)
		_add_box("Obstacle%d" % index, box.size, box.get_center(), obstacle_colour)


## Adds one solid grey box: something to stand on or bump into.
func _add_box(box_name: String, size: Vector3, centre: Vector3, colour: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.name = box_name
	body.position = centre
	body.add_child(visual)
	body.add_child(collider)
	add_child(body)
