class_name IslandPlaces
extends RefCounted
## The island study's tables (island_study.gd): the outlines traced from the owner's
## reference picture and where every model stands. Ground positions are x, z in metres;
## in the picture, right is (+x, -z) and down is (+x, +z).

## The sand's edge, from the lower end of the lagoon's mouth round the back to its upper end.
const SHORE: Array[Vector2] = [
	Vector2(3.76, 9.17), Vector2(4.69, 8.90), Vector2(5.40, 8.16), Vector2(6.16, 7.13), Vector2(6.71, 6.06), Vector2(6.96, 5.22), Vector2(6.99, 3.65), Vector2(6.79, 1.45), Vector2(6.66, -0.68),
	Vector2(6.39, -2.15), Vector2(6.75, -4.24), Vector2(6.61, -5.80), Vector2(7.15, -6.29), Vector2(6.19, -6.19), Vector2(4.46, -6.75), Vector2(2.69, -7.26), Vector2(1.26, -7.83), Vector2(-0.72, -7.28),
	Vector2(-6.79, -6.79), Vector2(-7.85, -1.79), Vector2(-6.66, 3.44), Vector2(-6.50, 6.14), Vector2(-5.77, 6.38), Vector2(-5.11, 6.41), Vector2(-3.99, 6.48), Vector2(-2.91, 7.09), Vector2(-1.84, 8.26),
]
## The outer edge of the rock rim that faces the viewer, in the same direction: its reflection lies below it.
const RIM: Array[Vector2] = [
	Vector2(3.76, 9.17), Vector2(4.85, 9.29), Vector2(5.86, 8.64), Vector2(6.73, 7.49), Vector2(7.33, 6.32), Vector2(7.63, 5.30), Vector2(7.66, 3.62), Vector2(7.46, 1.40), Vector2(7.33, -0.75),
	Vector2(7.06, -2.13), Vector2(7.42, -4.20), Vector2(7.28, -5.85),
]
## The lagoon's edge, from the upper end of its mouth round to the lower end.
const LAGOON: Array[Vector2] = [
	Vector2(-0.77, 7.91), Vector2(-0.45, 7.02), Vector2(-0.57, 6.00), Vector2(-0.64, 5.22), Vector2(-0.67, 4.38), Vector2(-0.09, 3.45), Vector2(0.96, 2.47), Vector2(2.47, 1.96), Vector2(4.13, 2.01),
	Vector2(5.07, 2.65), Vector2(5.88, 3.55), Vector2(6.48, 4.66), Vector2(6.32, 5.82), Vector2(5.78, 6.79), Vector2(4.91, 7.94), Vector2(3.83, 8.88),
]
## The lagoon's deeper water, laid in square tiles: it leaves a pale shelf along the near beach and runs out through the mouth.
const DEEP: Array[Vector2] = [
	Vector2(-0.77, 7.91), Vector2(-0.45, 7.02), Vector2(-0.57, 6.00), Vector2(-0.64, 5.22), Vector2(-0.67, 4.38), Vector2(-0.09, 3.45), Vector2(0.96, 2.47), Vector2(2.47, 1.96), Vector2(4.13, 2.01),
	Vector2(4.89, 2.97), Vector2(4.84, 3.73), Vector2(4.46, 4.97), Vector2(4.28, 6.30), Vector2(4.37, 7.20), Vector2(4.07, 8.36), Vector2(3.9, 9.3), Vector2(3.2, 9.9), Vector2(-0.6, 8.9),
]
## The lagoon's water outside the mouth, painted over the sea with a soft edge.
const MOUTH: Array[Vector2] = [
	Vector2(-0.98, 7.70), Vector2(3.59, 8.84), Vector2(3.11, 10.18), Vector2(1.13, 10.73), Vector2(-0.77, 10.34), Vector2(-1.89, 8.97),
]
## The shadow the shack and its palm throw on the sea.
const SHADE: Array[Vector2] = [
	Vector2(-10.35, 4.80), Vector2(-9.77, 3.37), Vector2(-7.82, 2.28), Vector2(-7.47, 4.65), Vector2(-7.34, 6.30), Vector2(-8.35, 6.80),
]
## The bare earth of the yard: everything behind the plaza's front edge and the strip beside the cabin.
const YARD: Array[Vector2] = [
	Vector2(-7.85, -1.79), Vector2(-6.79, -6.79), Vector2(-0.72, -7.28), Vector2(1.26, -7.83), Vector2(2.69, -7.26), Vector2(4.46, -6.75), Vector2(6.19, -6.19), Vector2(6.3, -5.8), Vector2(6.4, -4.3),
	Vector2(6.1, -2.8), Vector2(6.3, -1.5), Vector2(6.3, -0.9), Vector2(5.60, -0.46), Vector2(5.31, 1.27), Vector2(1.71, 1.71), Vector2(-0.98, 2.55), Vector2(-2.50, 1.79), Vector2(-5.05, 0.76), Vector2(-7.00, 0.57),
]
## The sea's colour down the picture, from above its top edge to below its bottom edge.
const SEA_ROWS: Array[Color] = [
	Color(0.65, 0.72, 0.68), Color(0.58, 0.67, 0.63), Color(0.47, 0.56, 0.53),
	Color(0.33, 0.42, 0.41), Color(0.2, 0.27, 0.28), Color(0.07, 0.11, 0.14),
]
## Every model on the island: where each copy stands as x, z, turn in degrees, height, scale.
const PLACES: Dictionary[String, Array] = {
	"env_shore_a": [[4.87, 8.39, 22.0, -2.41, 0.92], [6.47, 6.68, 63.0, -2.41, 0.99], [7.07, 4.18, 89.0, -2.41, 1.00], [6.94, 1.35, 94.0, -2.41, 1.00], [6.70, -1.53, 93.0, -2.41, 0.99], [6.79, -4.43, 89.0, -2.41, 0.99]],
	"env_shore_b": [[-5.74, 6.49, 350.0, -2.28, 0.94], [-3.89, 6.82, 341.0, -2.28, 0.92]],
	"env_stone_a": [[2.7, 9.5, 0.0, -2.2, 0.8], [3.2, 9.3, 120.0, -2.15, 0.7], [2.2, 9.8, 200.0, -2.2, 0.6], [2.9, 10.0, 70.0, -2.25, 0.7], [-0.7, 6.1, 40.0, -0.1, 1.5], [4.15, 1.6, 80.0, 0.0, 1.0],
		[-0.72, 2.15, 0.0, -0.05, 0.35], [-0.2, 2.5, 90.0, -0.05, 0.3], [0.99, 0.08, 30.0, 0.08, 0.45], [1.38, -0.38, 150.0, 0.08, 0.45], [3.6, -7.0, 0.0, -0.2, 1.0], [4.9, -6.6, 200.0, -0.2, 1.0]],
	"env_crag_a": [[-4.75, -3.65, 0.0, -2.7, 1.3], [-5.9, -1.3, 180.0, -1.3, 0.7]],
	"bld_hut_flat_a": [[-5.1, 2.2, 0.0, 0.0, 0.92]],
	"bld_stilt_house_a": [[-1.3, -3.4, 6.0, 0.0, 1.0]],
	"bld_stilt_hut_a": [[4.7, -3.2, 12.0, 0.0, 1.0]],
	"prop_water_tower_a": [[1.3, -6.4, 0.0, 0.02, 1.15]],
	"env_palm_a": [[-7.16, -0.34, 0.0, 2.5, 1.0], [-2.1, -7.45, 0.0, 0.75, 0.9]],
	"env_palm_b": [[-4.85, -3.25, 225.0, 4.7, 1.1], [-3.55, -4.35, 225.0, 3.7, 1.0], [5.95, -5.55, 225.0, 0.0, 1.1]],
	"env_palm_c": [[4.6, -4.8, 45.0, 0.0, 1.15]],
	"prop_deck_a": [
		[-2.0, -3.0, 0.0, 0.0, 1.0], [0.0, -3.0, 90.0, 0.0, 1.0], [2.0, -3.0, 180.0, 0.0, 1.0],
		[-2.0, -1.0, 90.0, 0.0, 1.0], [0.0, -1.0, 180.0, 0.0, 1.0], [2.0, -1.0, 270.0, 0.0, 1.0], [4.0, -1.0, 0.0, 0.0, 1.0],
		[-2.0, 1.0, 180.0, 0.0, 1.0], [0.0, 1.0, 270.0, 0.0, 1.0], [2.0, 1.0, 0.0, 0.0, 1.0], [4.0, 1.0, 90.0, 0.0, 1.0],
	],
	"prop_boardwalk_a": [[6.55, 3.5, 97.0, 0.0, 1.0], [6.75, 1.6, 97.0, 0.0, 1.0], [-1.95, 5.0, 90.0, 0.0, 1.0], [-1.9, 3.3, 90.0, 0.0, 1.0]],
	"prop_pergola_a": [[2.3, 2.8, 0.0, -0.65, 1.0]],
	"prop_pier_a": [[-2.3, 7.95, 0.0, -1.05, 1.0]],
	"prop_umbrella_a": [[-0.4, 1.3, 0.0, 0.11, 1.0]],
	"prop_buoy_a": [[1.6, 5.4, 0.0, -0.36, 1.0]],
	"prop_boat_a": [[-1.7, 10.2, 0.0, -0.38, 1.0], [2.3, 8.8, 180.0, -0.38, 1.0]],
	"prop_bench_a": [[2.64, 0.57, 0.0, 0.11, 1.0]],
	"prop_lifebuoy_a": [[4.0, 0.3, 0.0, 0.11, 1.0]],
	"env_plant_a": [[4.4, 8.6, 0.0, 0.0, 1.0], [5.9, 5.0, 120.0, -0.2, 0.6], [-6.3, 0.3, 40.0, 0.0, 1.8]],
	"prop_pot_a": [[5.47, 0.82, 0.0, 0.0, 1.0], [3.37, -1.23, 90.0, 0.11, 0.8], [2.12, -6.98, 0.0, 0.0, 0.8]],
	"env_fern_a": [[1.0, 1.32, 0.0, 0.11, 1.0], [-3.26, 2.05, 90.0, 0.0, 1.0], [-2.7, 0.1, 200.0, 0.0, 1.2], [-2.9, 3.4, 40.0, 0.0, 0.7], [-2.3, -0.7, 120.0, 0.11, 0.9]],
	"env_grass_a": [[6.33, -0.33, 0.0, -0.05, 1.0], [6.5, -2.2, 60.0, -0.05, 1.0], [-3.0, 5.85, 0.0, -0.05, 1.0], [-5.75, 6.1, 40.0, -0.05, 0.7], [6.0, -3.2, 30.0, -0.05, 1.0], [6.4, -4.1, 100.0, -0.05, 0.9], [6.1, -2.4, 200.0, -0.05, 0.8]],
	"env_bush_b": [[0.58, -0.94, 0.0, 0.11, 0.6], [-3.6, 5.6, 200.0, 0.0, 0.6], [-0.4, -6.2, 60.0, 0.0, 1.0], [-5.2, 5.9, 120.0, 0.0, 0.5],
		[-5.69, -2.51, 0.0, 3.50, 1.4], [-5.26, -2.94, 70.0, 2.90, 1.4], [-4.80, -3.40, 140.0, 2.49, 1.4], [-3.83, -3.17, 200.0, 2.74, 1.4], [-4.83, -2.17, 260.0, 2.84, 1.3], [-4.33, -2.67, 320.0, 2.33, 1.3]],
	"prop_barrel_a": [[0.48, -0.27, 0.0, 0.11, 1.0]],
	"prop_sack_a": [[0.5, -2.5, 0.0, 0.11, 1.0], [-6.07, 6.2, 0.0, 0.0, 0.8], [-5.1, 6.0, 90.0, 0.0, 0.8]],
	"prop_crate_stack_a": [[-1.04, -1.24, 0.0, 0.11, 0.85], [-2.9, 2.9, 90.0, 0.0, 0.9]],
	"prop_basket_a": [[0.0, -3.4, 0.0, 0.11, 1.0], [0.43, -5.78, 0.0, 0.0, 0.7]],
	"prop_rack_a": [[5.12, -1.19, 0.0, 0.0, 1.0]],
	"prop_rail_a": [[7.2, 1.6, 97.0, 0.0, 1.0], [-2.9, 1.0, 90.0, 0.0, 0.8]],
	"prop_planks_a": [[6.35, 0.75, 90.0, 0.0, 1.0]],
	"env_grass_tuft_a": [[-6.4, 5.0, 0.0, 0.0, 1.5], [-6.35, 5.75, 60.0, 0.0, 1.5], [-6.2, 4.2, 120.0, 0.0, 1.5], [-5.6, 4.8, 200.0, 0.0, 1.3]],
	"prop_lantern_a": [[5.6, -1.35, 0.0, 1.4, 1.0]],
}
