extends StyleStage
## The island study (docs/STYLE_BIBLE.md, "The island study"): a small island put together
## model by model after one of the owner's reference pictures, to measure how close the
## project's untextured low-poly pipeline comes to it. Seen straight on from a corner, as
## the picture is, with a camera that has no perspective. A study, not part of the game.
## The outlines and the models' places are in island_places.gd.

## The camera: how steeply it looks down, from which corner, and how many metres it sees top to bottom.
@export_range(20.0, 80.0, 1.0, "degrees") var view_pitch: float = 45.0
@export_range(-180.0, 180.0, 1.0, "degrees") var view_turn: float = 45.0
@export_range(5.0, 60.0, 0.01, "suffix:m") var view_height: float = 21.43
@export var look_at_point: Vector3 = Vector3.ZERO
## The soft light from the viewer's side: how high it stands and where it comes from.
@export_range(0.0, 90.0, 1.0, "degrees") var fill_height: float = 20.0
@export_range(-180.0, 180.0, 1.0, "degrees") var fill_turn: float = 0.0
## How far the sea and the lagoon lie below the sand, and how far down the island's sides go.
@export_range(0.0, 3.0, 0.05, "suffix:m") var sea_drop: float = 2.0
@export_range(0.0, 2.0, 0.05, "suffix:m") var lagoon_drop: float = 0.3
@export_range(0.0, 4.0, 0.1, "suffix:m") var island_depth: float = 2.3
## The sea is painted this many picture heights tall, so it also fills wider screens.
@export_range(1.0, 4.0, 0.1) var sea_reach: float = 1.3
## Colours: sand, the yard's earth, the lagoon from rim to middle, and the patches on the sea.
@export var sand_colour: Color = Color(0.86, 0.8, 0.68)
@export var sand_side_colour: Color = Color(0.74, 0.7, 0.58)
@export var yard_colour: Color = Color(0.63, 0.5, 0.38)
@export var lagoon_rim_colour: Color = Color(0.45, 0.76, 0.7)
@export var lagoon_colour: Color = Color(0.24, 0.58, 0.55)
@export var lagoon_deep_colour: Color = Color(0.15, 0.49, 0.47)
@export var mouth_colour: Color = Color(0.18, 0.55, 0.52, 1.0)
@export var shade_colour: Color = Color(0.2, 0.28, 0.3, 0.5)
@export var reflection_colour: Color = Color(0.3, 0.43, 0.42, 0.3)
## How far the mouth's shallows and the island's dark reflection fade out into the sea.
@export_range(0.0, 6.0, 0.1, "suffix:m") var mouth_fade: float = 1.2
@export_range(0.0, 6.0, 0.1, "suffix:m") var reflection_fade: float = 0.8
## How far down the picture the rim's reflection reaches, and how much shorter every second step of it is.
@export_range(0.0, 6.0, 0.1, "suffix:m") var reflection_reach: float = 1.8
@export_range(0.0, 1.0, 0.05) var reflection_step: float = 0.25
@export_range(0.0, 6.0, 0.1, "suffix:m") var shade_fade: float = 0.4
## How far inside the deeper water its darkest tiles begin, how big a tile is, and how much the tiles differ in brightness.
@export_range(0.0, 3.0, 0.05, "suffix:m") var lagoon_deep_inset: float = 0.8
@export_range(0.1, 1.0, 0.05, "suffix:m") var tile_size: float = 0.3
@export_range(0.0, 0.3, 0.01) var tile_vary: float = 0.06


func _init() -> void:
	# Warm sun from behind on the right, so the soft shadows fall towards the lower left.
	sun_height = 46.0
	sun_turn = 135.0
	sun_energy = 0.6
	ambient_energy = 0.33
	ambient_colour = Color(0.72, 0.78, 0.86)
	shadow_strength = 0.9
	shadow_softness = 1.2
	shadow_distance = 120.0
	bounce_energy = 0.3
	linear_sun_scale = 1.8
	linear_ambient_scale = 1.5
	sky_colour = IslandPlaces.SEA_ROWS[IslandPlaces.SEA_ROWS.size() - 1]
	haze_density = 0.0


func _ready() -> void:
	add_light()
	# The stage's bounce light is turned to shine from the viewer's side, so the walls that
	# face the lower left are lit as softly as the picture's are.
	var fill: DirectionalLight3D = get_node_or_null("Bounce") as DirectionalLight3D
	if fill != null:
		fill.rotation_degrees = Vector3(-fill_height, fill_turn, 0.0)
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = view_height
	camera.far = 200.0
	add_child(camera)
	var back: Vector3 = Vector3(0.0, 0.0, 60.0).rotated(Vector3.RIGHT, deg_to_rad(-view_pitch)).rotated(Vector3.UP, deg_to_rad(view_turn))
	camera.position = look_at_point + back
	camera.look_at(look_at_point, Vector3.UP)
	camera.make_current()
	# The sea, the island's dark reflection on it and the shack's shadow on it.
	_add_named("Sea", IslandWater.sea(camera, IslandPlaces.SEA_ROWS, sea_reach, -sea_drop))
	var shore: PackedVector2Array = PackedVector2Array(IslandPlaces.SHORE)
	_add_named("Reflection", IslandWater.patch(_mirror(PackedVector2Array(IslandPlaces.RIM)), reflection_fade, -sea_drop + 0.02, reflection_colour))
	_add_named("Shade", IslandWater.patch(PackedVector2Array(IslandPlaces.SHADE), shade_fade, -sea_drop + 0.03, shade_colour))
	# The lagoon: a pale shelf, and deeper water laid over it in square tiles of two depths.
	var lagoon: PackedVector2Array = PackedVector2Array(IslandPlaces.LAGOON)
	lagoon.append_array(PackedVector2Array([shore[0], shore[shore.size() - 1]]))
	add_flat("Lagoon", Geometry2D.offset_polygon(lagoon, 0.3)[0], -lagoon_drop, lagoon_rim_colour)
	var deep: PackedVector2Array = PackedVector2Array(IslandPlaces.DEEP)
	_add_named("LagoonMid", IslandWater.tiles(deep, tile_size, -lagoon_drop + 0.01, lagoon_colour, tile_vary))
	_add_named("LagoonDeep", IslandWater.tiles(Geometry2D.offset_polygon(deep, -lagoon_deep_inset)[0], tile_size, -lagoon_drop + 0.02, lagoon_deep_colour, tile_vary))
	_add_named("Mouth", IslandWater.patch(PackedVector2Array(IslandPlaces.MOUTH), mouth_fade, -lagoon_drop + 0.04, mouth_colour))
	# The island: a slab of sand with the lagoon cut into its near edge, and bare earth behind the cabin.
	var island: PackedVector2Array = shore.duplicate()
	island.append_array(PackedVector2Array(IslandPlaces.LAGOON))
	add_flat("Island", island, 0.0, sand_colour, island_depth, sand_side_colour)
	add_flat("Yard", PackedVector2Array(IslandPlaces.YARD), 0.02, yard_colour)
	for model: String in IslandPlaces.PLACES:
		var places: Array[Transform3D] = []
		for at: Array in IslandPlaces.PLACES[model]:
			places.append(place(at[0], at[1], at[2], at[3], at[4]))
		add_models(model, places)
	add_readout(tr("ISLAND STUDY"))


## The shape of the rim's reflection: the shore's near edge, and the same edge moved down the picture in uneven steps.
func _mirror(shore: PackedVector2Array) -> PackedVector2Array:
	var mirror: PackedVector2Array = shore.duplicate()
	for index: int in range(shore.size() - 1, -1, -1):
		mirror.append(shore[index] + Vector2.ONE * reflection_reach * (1.0 - reflection_step * float(index % 2)))
	return mirror


func _add_named(node_name: String, node: Node3D) -> void:
	node.name = node_name
	add_child(node)
