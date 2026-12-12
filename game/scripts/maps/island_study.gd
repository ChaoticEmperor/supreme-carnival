extends StyleStage
## The island study (docs/STYLE_BIBLE.md, "The island study"): a small island put together
## model by model after one of the owner's reference pictures, to measure how close the
## project's untextured low-poly pipeline comes to it. Seen straight on from a corner, as
## the picture is, with a camera that has no perspective. A study, not part of the game.

## The camera: how steeply it looks down, from which corner, and how many metres it sees top to bottom.
@export_range(20.0, 80.0, 1.0, "degrees") var view_pitch: float = 45.0
@export_range(-180.0, 180.0, 1.0, "degrees") var view_turn: float = 45.0
@export_range(5.0, 60.0, 0.5, "suffix:m") var view_height: float = 24.6
@export var look_at_point: Vector3 = Vector3(-0.3, 0.0, -0.8)
## How far the water lies below the sand, and how far down the island's stone sides go.
@export_range(0.0, 2.0, 0.05, "suffix:m") var water_drop: float = 0.6
@export_range(0.0, 4.0, 0.1, "suffix:m") var island_depth: float = 1.6

## The lagoon's edge on the ground (x, z), from where it meets the sea round to where it meets it again.
const LAGOON: Array[Vector2] = [
	Vector2(-1.6, 8.3), Vector2(2.5, 7), Vector2(4.6, 5.6), Vector2(5.4, 3.4), Vector2(4.1, 1.6),
	Vector2(1.5, 1.4), Vector2(-0.9, 2.5), Vector2(-3, 5.1), Vector2(-3.4, 8.3),
]
## Every model on the island: where each copy stands as x, z, turn in degrees, height, scale.
const PLACES: Dictionary[String, Array] = {
	"bld_stilt_house_a": [[-1.75, -3.5, 90.0, 0.0, 1.0]],
	"prop_steps_a": [[1.91, -3.02, 90.0, 0.0, 1.0], [5.4, -1.15, 0.0, -0.2, 1.0]],
	"bld_stilt_hut_a": [[4.0, -3.0, 0.0, 0.0, 1.0]],
	"bld_hut_flat_a": [[-5.3, 2.0, 90.0, 0.0, 1.0]],
	"prop_awning_a": [[-3.94, 2.3, 90.0, 0.0, 1.0]],
	"prop_water_tower_a": [[2.2, -6.2, 20.0, 0.0, 1.0]],
	"env_crag_a": [[-5.3, -4.3, 60.0, -0.2, 1.3]],
	"env_palm_a": [[-7.2, -6.94, 200.0, 2.4, 0.76], [-3.2, -6.5, 80.0, 0.0, 0.85], [6.2, -5.0, 20.0, 0.0, 0.76], [-6.0, -4.04, 130.0, 4.4, 0.62], [6.3, 0.2, 330.0, 0.0, 0.66]],
	"env_palm_b": [[0.2, -6.6, 0.0, 0.0, 0.85], [6.4, -2.4, 160.0, 0.0, 0.76], [-4.2, -1.0, 60.0, 0.0, 0.66], [1.6, 6.5, 200.0, 0.0, 0.43], [-2.4, 5.4, 90.0, 0.0, 0.38], [4.9, 5.8, 20.0, 0.0, 0.38]],
	"env_shore_a": [[5.2, 8.1, 0.0, -1.0, 1.0], [8.1, 5.2, 90.0, -1.0, 1.0], [8.1, -0.8, 90.0, -1.0, 1.0], [-8.1, 5.2, 270.0, -1.0, 1.0], [-8.1, -0.8, 270.0, -1.0, 1.0], [5.2, -8.1, 180.0, -1.0, 1.0]],
	"env_shore_b": [[0.4, 8.1, 0.0, -1.0, 1.0], [-5.9, 8.1, 0.0, -1.0, 1.15], [8.1, -5.9, 90.0, -1.0, 1.1], [0.4, -8.1, 180.0, -1.0, 1.0], [7.7, 7.7, 45.0, -1.0, 0.8], [-3.9, 6.4, 80.0, -1.0, 0.45]],
	"env_stone_a": [[-3.4, 6.0, 20.0, -0.5, 1.2], [-1.0, 6.9, 100.0, -0.5, 1.0], [3.2, 6.4, 40.0, 0.0, 1.0], [-6.1, 5.6, 0.0, 0.0, 1.0], [5.7, 5.0, 70.0, 0.0, 1.0], [-3.6, -0.2, 30.0, 0.0, 0.8], [2.9, 4.6, 0.0, -0.5, 0.9], [-9.0, 6.4, 0.0, -0.6, 1.4], [5.2, 9.2, 50.0, -0.6, 1.3], [8.7, 2.0, 0.0, -0.7, 1.5], [2.0, 8.7, 30.0, -0.7, 1.5], [8.4, 8.0, 60.0, -0.7, 1.6], [-8.5, 2.5, 0.0, -0.7, 1.4], [8.6, -3.5, 20.0, -0.7, 1.5], [-2.2, 8.4, 70.0, -0.7, 1.2]],
	"prop_deck_a": [[-1.3, -0.3, 0.0, 0.0, 1.15], [1.7, -0.3, 0.0, 0.0, 1.15], [4.7, -0.3, 0.0, 0.0, 1.15], [1.7, 2.7, 0.0, -0.02, 1.15], [4.7, 0.9, 90.0, 0.02, 1.15], [-1.3, 0.5, 90.0, 0.03, 0.69]],
	"prop_dock_a": [[5.6, 3.6, 20.0, -0.45, 1.0], [-4.2, 6.2, 90.0, -0.45, 0.8]],
	"prop_rail_a": [[5.2, 2.3, 90.0, 0.0, 1.0], [3.1, 1.3, 0.0, 0.0, 0.9], [-5.0, 5.4, 90.0, 0.1, 0.8]],
	"prop_umbrella_a": [[-1.8, 0.4, 0.0, 0.0, 1.0]],
	"prop_bench_a": [[2.2, -0.4, 20.0, 0.1, 0.8]],
	"prop_pergola_a": [[2.0, 2.2, 0.0, 0.1, 1.0]],
	"prop_buoy_a": [[1.2, 4.6, 0.0, -0.55, 1.0]],
	"prop_boat_a": [[-0.9, 4.6, 130.0, -0.5, 0.6], [3.2, 3.6, 40.0, -0.5, 0.5], [-5.8, 9.0, 20.0, -0.5, 0.7]],
	"prop_lifebuoy_a": [[3.6, 0.9, 30.0, 0.1, 1.0], [-4.0, 3.3, 90.0, 0.0, 1.0]],
	"prop_ladder_a": [[-4.83, 8.68, 0.0, -1.2, 1.0]],
	"prop_barrel_a": [[0.5, -1.2, 0.0, 0.1, 1.0], [5.9, 0.9, 30.0, 0.1, 1.0], [-4.4, 3.6, 0.0, 0.0, 0.8], [3.4, 1.9, 10.0, 0.1, 0.8], [5.8, -1.2, 0.0, 0.1, 0.9], [-0.2, -1.3, 0.0, 0.1, 0.8]],
	"prop_crate_a": [[3.2, -1.2, 15.0, 0.1, 0.6], [-0.3, 1.0, 40.0, 0.1, 0.5], [6.0, 0.1, 0.0, 0.1, 0.6], [3.3, -0.6, 50.0, 0.1, 0.45], [-3.9, 4.3, 10.0, 0.0, 0.5], [5.0, 2.9, 0.0, 0.2, 0.5]],
	"prop_pot_a": [[0.4, 0.6, 0.0, 0.1, 1.0], [2.6, -1.5, 50.0, 0.1, 1.0], [-3.4, -1.4, 20.0, 0.0, 1.0], [4.6, 1.9, 0.0, 0.1, 1.2], [1.2, -1.4, 80.0, 0.1, 0.9], [-0.9, 2.0, 0.0, 0.0, 1.1]],
	"env_bush_b": [[5.6, -5.8, 0.0, 0.0, 1.0], [-3.8, -2.2, 40.0, 0.0, 0.9], [6.2, 2.0, 0.0, 0.0, 0.8], [0.9, -6.0, 80.0, 0.0, 1.1], [-6.4, -1.0, 20.0, 0.0, 1.0], [6.4, -3.6, 60.0, 0.0, 0.8], [-6.2, 6.0, 0.0, 0.0, 0.7]],
	"env_fern_a": [[-6.2, 4.4, 0.0, 0.0, 1.0], [-4.6, 5.6, 40.0, 0.0, 1.0], [4.2, 6.0, 10.0, 0.0, 1.2], [6.0, 2.9, 70.0, 0.0, 1.0], [-0.6, -1.6, 0.0, 0.1, 1.1], [5.2, -5.2, 30.0, 0.0, 1.3], [-2.4, 2.6, 0.0, 0.0, 1.0], [-6.3, -0.2, 0.0, 0.0, 1.2], [3.6, 5.6, 50.0, 0.0, 1.0], [-3.2, 0.9, 0.0, 0.0, 0.9], [1.9, 6.6, 0.0, 0.0, 1.0], [6.0, -0.6, 0.0, 0.1, 0.9]],
	"env_grass_tuft_a": [[-5.6, 4.9, 0.0, 0.0, 1.6], [-3.0, 3.4, 30.0, 0.0, 1.5], [2.6, 6.3, 0.0, 0.0, 1.6], [5.4, 4.4, 60.0, 0.0, 1.5], [-2.6, 1.4, 0.0, 0.0, 1.4], [6.3, 1.2, 0.0, 0.0, 1.5], [-6.5, 3.0, 20.0, 0.0, 1.5], [0.0, 1.6, 0.0, 0.0, 1.4], [4.4, -6.2, 0.0, 0.0, 1.6], [-1.8, -6.3, 0.0, 0.0, 1.6]],
	"prop_porch_a": [[0.64, -4.02, 90.0, 0.0, 1.0]],
	"prop_sack_a": [[3.2, -1.7, 20.0, 0.1, 1.0], [-4.6, 4.0, 70.0, 0.0, 1.0], [5.5, 1.6, 0.0, 0.1, 0.9]],
	"prop_planks_a": [[-2.9, -0.7, 30.0, 0.0, 1.0], [5.9, 2.9, 80.0, 0.0, 0.8]],
	"prop_lantern_a": [[0.3, 1.5, 200.0, 0.1, 1.0], [5.9, -1.7, 180.0, 0.1, 1.0], [-3.5, 3.1, 270.0, 0.0, 1.0]],
	"prop_rack_a": [[-6.0, 4.6, 60.0, 0.0, 1.0], [6.1, -3.4, 90.0, 0.0, 1.0]],
}


func _init() -> void:
	# Warm sun from the right of the picture, strong cool fill and pale soft shadows.
	sun_height = 50.0
	sun_turn = 62.0
	sun_energy = 0.62
	ambient_energy = 0.5
	ambient_colour = Color(0.72, 0.78, 0.86)
	shadow_strength = 0.6
	shadow_softness = 3.0
	shadow_distance = 120.0
	bounce_energy = 0.12
	linear_sun_scale = 1.8
	linear_ambient_scale = 1.5
	sky_colour = Palette.SEA_DARK
	haze_density = 0.0


func _ready() -> void:
	add_light()
	# The sea: pale behind the island, dark towards the edges of the picture.
	var sea: PackedVector2Array = PackedVector2Array()
	for step: int in 16:
		sea.append(Vector2(-12.0, -12.0) + Vector2.RIGHT.rotated(TAU * float(step) / 16.0) * 70.0)
	add_flat("Sea", sea, -water_drop - 0.04, Palette.SEA_LIGHT, 0.0, Color.BLACK, Palette.SEA_DARK)
	# A thin band of shallow green against the island's stones.
	add_ring("SeaShallow", 8.6, 1.8, -water_drop - 0.02, Color(Palette.WATER_SHALLOW.lerp(Palette.SEA_GREY, 0.4), 0.55))
	var lagoon: PackedVector2Array = PackedVector2Array(LAGOON)
	add_flat("Lagoon", Geometry2D.offset_polygon(lagoon, 0.3)[0], -water_drop, Palette.WATER_SHALLOW.lerp(Palette.FOAM, 0.45))
	add_flat("LagoonMid", Geometry2D.offset_polygon(lagoon, -0.5)[0], -water_drop + 0.01, Palette.WATER_SHALLOW.lerp(Palette.FOAM, 0.15))
	add_flat("LagoonDeep", Geometry2D.offset_polygon(lagoon, -1.3)[0], -water_drop + 0.02, Palette.WATER_SHALLOW.lerp(Palette.WATER_DEEP, 0.12))
	# The island: a slab of sand with stone sides, with the lagoon cut into its near edge.
	var island: PackedVector2Array = PackedVector2Array([Vector2(-8.3, 8.3), Vector2(-8.5, -1.1), Vector2(-8, -8.2), Vector2(0.6, -8.5), Vector2(8.2, -8), Vector2(8.5, 0.6), Vector2(8.2, 8.2)])
	island.append_array(lagoon)
	add_flat("Island", island, 0.0, Palette.SAND_WARM.lerp(Palette.ROCK_WARM_TOP, 0.35), island_depth, Palette.SAND_WARM.darkened(0.12))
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
	var back: Vector3 = Vector3(0.0, 0.0, 40.0).rotated(Vector3.RIGHT, deg_to_rad(-view_pitch)).rotated(Vector3.UP, deg_to_rad(view_turn))
	camera.position = look_at_point + back
	camera.look_at(look_at_point, Vector3.UP)
	camera.make_current()
	add_readout(tr("ISLAND STUDY"))


## A band on the sea round a square of the given half-width: `colour` at the square, fading to nothing `width` further out.
func add_ring(ring_name: String, half: float, width: float, y: float, colour: Color) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clear: Color = Color(colour, 0.0)
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for index: int in 4:
		var a: Vector2 = corners[index]
		var b: Vector2 = corners[(index + 1) % 4]
		var points: Array[Vector2] = [a * half, b * half, b * (half + width), a * half, b * (half + width), a * (half + width)]
		for at: int in 6:
			tool.set_color(colour if at in [0, 1, 3] else clear)
			tool.add_vertex(Vector3(points[at].x, y, points[at].y))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.name = ring_name
	ring.mesh = tool.commit()
	add_child(ring)
