extends StyleStage
## The island study (docs/STYLE_BIBLE.md, "The island study"): a small island put together
## model by model after one of the owner's reference pictures, to measure how close the
## project's untextured low-poly pipeline comes to it. Seen straight on from a corner, as
## the picture is, with a camera that has no perspective. A study, not part of the game.

## The camera: how steeply it looks down, from which corner, and how many metres it sees top to bottom.
@export_range(20.0, 80.0, 1.0, "degrees") var view_pitch: float = 52.0
@export_range(-180.0, 180.0, 1.0, "degrees") var view_turn: float = 45.0
@export_range(5.0, 60.0, 0.5, "suffix:m") var view_height: float = 22.5
@export var look_at_point: Vector3 = Vector3(0.1, 0.9, 0.0)
## How far the water lies below the sand, and how far down the island's stone sides go.
@export_range(0.0, 2.0, 0.05, "suffix:m") var water_drop: float = 0.4
@export_range(0.0, 4.0, 0.1, "suffix:m") var island_depth: float = 1.6

## The lagoon's edge on the ground (x, z), from where it meets the sea round to where it meets it again.
const LAGOON: Array[Vector2] = [
	Vector2(-1.4, 7.2), Vector2(2.0, 5.9), Vector2(3.7, 4.6), Vector2(4.3, 2.8), Vector2(3.3, 1.4),
	Vector2(1.2, 1.2), Vector2(-0.8, 2.1), Vector2(-2.6, 4.2), Vector2(-3.0, 7.2),
]
## Every model on the island: where each copy stands as x, z, turn in degrees, height, scale.
const PLACES: Dictionary[String, Array] = {
	"bld_stilt_house_a": [[-1.75, -3.35, 90.0]],
	"prop_steps_a": [[1.27, -2.35, 90.0], [4.0, -0.9, 0.0, -0.2]],
	"bld_stilt_hut_a": [[3.2, -3.2, 0.0]],
	"bld_hut_flat_a": [[-5.4, 1.4, 90.0]],
	"prop_awning_a": [[-3.25, 1.4, 90.0]],
	"prop_water_tower_a": [[2.6, -6.0, 20.0]],
	"env_crag_a": [[-5.4, -4.4, 96.0, -0.2, 1.4]],
	"env_palm_a": [[-6.3, -6.2, 200.0, 2.5, 0.75], [-3.3, -6.4, 80.0, 0.0, 0.86], [6.1, -4.7, 20.0, 0.0, 0.75], [-5.6, -3.0, 130.0, 4.6, 0.6]],
	"env_palm_b": [[0.4, -6.5, 0.0, 0.0, 0.9], [6.3, -2.2, 160.0, 0.0, 0.75], [-4.3, -0.9, 60.0, 0.0, 0.68], [1.4, 6.4, 200.0, 0.0, 0.41], [-2.6, 5.6, 90.0, 0.0, 0.38]],
	"env_shore_a": [[4.75, 7.2, 4.0, -0.9, 0.75], [7.2, 4.75, 92.0, -0.9, 0.75], [7.2, -3.15, 268.0, -0.9, 0.75], [-7.2, 4.75, 90.0, -0.9, 0.75]],
	"env_shore_b": [[0.8, 7.3, 3.0, -0.9, 0.75], [-5.3, 7.2, 178.0, -0.9, 0.75], [7.2, 0.8, 88.0, -0.9, 0.75], [7.1, -5.9, 95.0, -0.9, 0.75], [-7.2, 1.2, 272.0, -0.9, 0.75], [-3.3, 5.6, 80.0, -1.0, 0.4]],
	"prop_deck_a": [[-1.3, -0.3, 0.0], [1.7, -0.3, 0.0], [4.7, -0.3, 0.0], [1.7, 2.7, 0.0, -0.02], [4.7, 0.6, 90.0, 0.02]],
	"prop_dock_a": [[5.4, 3.3, 20.0, -0.45], [-4.2, 6.2, 90.0, -0.45, 0.8]],
	"prop_umbrella_a": [[-2.3, 0.3, 0.0]],
	"prop_pergola_a": [[1.2, 2.3, 0.0, 0.1]],
	"prop_buoy_a": [[0.6, 4.2, 0.0, -0.55]],
	"prop_ladder_a": [[-4.2, 7.75, 0.0, -1.2]],
	"prop_barrel_a": [[0.9, -0.9, 0.0], [5.6, 0.9, 30.0], [-4.3, 3.2, 0.0, 0.0, 0.8], [3.4, 1.6, 10.0, 0.1, 0.8]],
	"prop_crate_a": [[3.0, -0.9, 15.0, 0.1, 0.6], [-0.3, 0.6, 40.0, 0.1, 0.5], [5.9, -0.2, 0.0, 0.1, 0.6]],
	"prop_pot_a": [[0.6, 0.3, 0.0, 0.1], [2.6, -1.3, 50.0, 0.1], [-3.4, -1.2, 20.0], [4.9, 2.0, 0.0, 0.0, 1.2]],
	"env_fern_a": [[-6.2, 4.2, 0.0], [-5.0, 5.3, 40.0], [4.6, 5.4, 10.0, 0.0, 1.3], [6.2, 1.9, 70.0], [-0.6, -1.4, 0.0, 0.0, 1.2], [5.4, -5.6, 30.0, 0.0, 1.4], [-2.2, 2.4, 0.0], [-6.4, -0.6, 0.0, 0.0, 1.3]],
}


func _init() -> void:
	# Low warm sun from the right of the picture, strong cool fill, a grey-green sea and sky.
	sun_height = 52.0
	sun_turn = 62.0
	sun_energy = 0.8
	ambient_energy = 0.55
	sky_colour = Palette.SEA_GREY.lerp(Color.WHITE, 0.12)
	haze_density = 0.0


func _ready() -> void:
	add_light()
	var sea: PackedVector2Array = PackedVector2Array([Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80)])
	add_flat("Sea", sea, -water_drop - 0.02, Palette.SEA_GREY)
	var lagoon: PackedVector2Array = PackedVector2Array(LAGOON)
	add_flat("Lagoon", Geometry2D.offset_polygon(lagoon, 0.3)[0], -water_drop, Palette.WATER_SHALLOW.lerp(Palette.FOAM, 0.35))
	add_flat("LagoonDeep", Geometry2D.offset_polygon(lagoon, -0.8)[0], -water_drop + 0.01, Palette.WATER_SHALLOW)
	# The island: a slab of sand with stone sides, with the lagoon cut into its near edge.
	var island: PackedVector2Array = PackedVector2Array([Vector2(-7.2, 7.2), Vector2(-7.4, -1.0), Vector2(-7.0, -7.1), Vector2(0.5, -7.4), Vector2(7.1, -7.0), Vector2(7.4, 0.5), Vector2(7.1, 7.1)])
	island.append_array(lagoon)
	add_flat("Island", island, 0.0, Palette.SAND_WARM.lerp(Palette.SAND_PALE, 0.4), island_depth, Palette.SAND_WARM.darkened(0.12))
	for model: String in PLACES:
		var places: Array[Transform3D] = []
		for at: Array in PLACES[model]:
			places.append(place(at[0], at[1], at[2], at[3] if at.size() > 3 else 0.0, at[4] if at.size() > 4 else 1.0))
		add_models(model, places)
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
	add_readout(tr("ISLAND STUDY"))
