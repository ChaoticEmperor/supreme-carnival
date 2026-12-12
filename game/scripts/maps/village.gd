extends Node3D
## The village map: the world (VillageWorld), the player, the follow camera, the touch
## controls, the displays, the horde and the loot, the day and night light and the
## director that runs the play-through. Everything is built in code.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const FollowCameraScript: GDScript = preload("res://scripts/camera/follow_camera.gd")
const TouchControlsScript: GDScript = preload("res://scripts/ui/touch_controls.gd")
const HudScript: GDScript = preload("res://scripts/ui/hud.gd")
const DirectorScript: GDScript = preload("res://scripts/maps/run_director.gd")

## Length of each side of the square the player can walk in.
@export_range(10.0, 400.0, 1.0, "suffix:m") var arena_size: float = 100.0
## Unseen walls this high close the map at its edges, behind the trees.
@export_range(0.5, 10.0, 0.5, "suffix:m") var wall_height: float = 3.0
## Zombies that find no free spot near the player appear this far inside the edge,
## which is inside the clearing and clear of the forest.
@export_range(0.5, 30.0, 0.5, "suffix:m") var edge_spawn_inset: float = 9.0

var player: Player
var camera: FollowCamera
var touch_controls: TouchControls
var hud: Hud
var director: RunDirector
var loot: LootSpawner
var light: DayNightLight
var world: VillageWorld
var horde: HordeManager
var waves: WaveDirector
var readout: DebugReadout
var views: HordeViews

func _ready() -> void:
	light = DayNightLight.new()
	light.name = "Light"
	add_child(light)
	world = VillageWorld.new()
	world.name = "World"
	world.size = arena_size
	add_child(world)
	_build_walls()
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
	horde.setup(arena_size, world.footprints, player)
	views = HordeViews.new()
	views.name = "HordeViews"
	add_child(views)
	views.setup(horde)
	waves = WaveDirector.new()
	waves.name = "Waves"
	add_child(waves)
	waves.edge_inset = edge_spawn_inset
	waves.setup(horde, arena_size)
	readout = DebugReadout.new()
	readout.name = "DebugReadout"
	add_child(readout)
	readout.models_toggled.connect(func(mode: int) -> void: views.show_mode(mode as HordeViews.Mode))
	loot = LootSpawner.new()
	loot.name = "Loot"
	add_child(loot)
	loot.setup(horde.field, player, GameState.balance, arena_size)


func _build_walls() -> void:
	var half: float = arena_size / 2.0
	var long_side: Vector3 = Vector3(arena_size + 2.0, wall_height, 1.0)
	var short_side: Vector3 = Vector3(1.0, wall_height, arena_size)
	var y: float = wall_height / 2.0
	_add_wall("WallNorth", long_side, Vector3(0.0, y, -half - 0.5))
	_add_wall("WallSouth", long_side, Vector3(0.0, y, half + 0.5))
	_add_wall("WallWest", short_side, Vector3(-half - 0.5, y, 0.0))
	_add_wall("WallEast", short_side, Vector3(half + 0.5, y, 0.0))


## Adds one unseen wall: something to bump into at the edge of the map.
func _add_wall(wall_name: String, size: Vector3, centre: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.name = wall_name
	body.position = centre
	body.add_child(collider)
	add_child(body)
