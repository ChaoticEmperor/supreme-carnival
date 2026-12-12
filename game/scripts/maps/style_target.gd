extends StyleStage
## The style target (docs/STYLE_BIBLE.md): a small standalone scene that shows the look
## the whole game is to have, before anything else is changed. A corner of an island:
## one coast cottage, a run of cliff blocks, pines, autumn bushes, a boardwalk that
## becomes a dock, stylized water, and the sun, sky and haze that go with them.
## Seen from the game camera's angle. Everything is built in code, in batches, with
## what style_stage.gd offers.

## Where the game camera sits relative to what it looks at (follow_camera.gd).
@export var camera_offset: Vector3 = Vector3(0.0, 19.0, 12.5)
@export_range(20.0, 100.0, 1.0, "degrees") var view_angle: float = 32.0
@export var look_at_point: Vector3 = Vector3(1.0, 0.0, 0.5)
## 1 is the game camera's distance; more pulls back along the same line for an overview.
@export_range(0.5, 4.0, 0.05) var view_distance: float = 1.0
## How far the water lies below the sand.
@export_range(0.0, 2.0, 0.05, "suffix:m") var water_drop: float = 0.3


func _ready() -> void:
	add_light()
	var shore: PackedVector2Array = PackedVector2Array([
		Vector2(-40, -40), Vector2(11, -40), Vector2(12.5, -9), Vector2(10.5, -4.5), Vector2(11.5, -1),
		Vector2(9, 2.2), Vector2(4, 3.6), Vector2(-2, 3.0), Vector2(-7, 4.4), Vector2(-12, 3.8), Vector2(-40, 5),
	])
	add_flat("Sand", shore, 0.0, Palette.SAND_WARM)
	add_flat("Grass", PackedVector2Array([
		Vector2(-40, -40), Vector2(8.5, -40), Vector2(9.5, -8), Vector2(7.5, -3.5), Vector2(8, -1),
		Vector2(5.5, 0.6), Vector2(1, 0.2), Vector2(-3, 1.2), Vector2(-8, 1.6), Vector2(-13, 0.8), Vector2(-40, 2),
	]), 0.03, Palette.GRASS_SUN)
	# A deeper green where the ground is shaded by use: round the house and under the trees.
	add_flat("GrassDeep", PackedVector2Array([
		Vector2(-12, -9), Vector2(-5, -10.5), Vector2(2, -9.5), Vector2(4.5, -6), Vector2(2.5, -1.4),
		Vector2(-2, -0.6), Vector2(-7, -1.2), Vector2(-11, -3.5),
	]), 0.05, Palette.PINE_SUN.lerp(Palette.GRASS_SUN, 0.45))
	var water: WaterPlane = WaterPlane.new()
	water.name = "Water"
	water.position.y = -water_drop
	add_child(water)
	water.deep_distance = 10.0
	water.build(shore)
	add_models("bld_cottage_a", [place(-3.5, -4.0, 14.0)])
	add_models("env_cliff_a", [place(10.8, -8.0, 84.0), place(-9.5, 4.6, 6.0, -0.5)])
	add_models("env_rock_c", [place(8.6, 1.2, 40.0), place(-2.6, 2.6, 130.0, -0.1, 0.7)])
	add_models("env_tree_pine_d", [place(-9.5, -6.5, 0.0), place(3.4, -8.2, 50.0, 0.0, 1.12)])
	add_models("env_tree_pine_e", [place(-7.2, -3.6, 20.0)])
	add_models("env_bush_a", [place(1.6, -2.6, 0.0), place(-7.4, -0.6, 140.0, 0.0, 0.85)])
	# A boardwalk from the door that becomes a dock over the water.
	add_models("prop_dock_a", [place(1.2, 1.5, 78.0, -0.4), place(2.0, 5.4, 78.0, -0.4), place(2.8, 9.3, 78.0, -0.4)])
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	camera.fov = view_angle
	add_child(camera)
	camera.position = look_at_point + camera_offset * view_distance
	camera.look_at(look_at_point, Vector3.UP)
	camera.make_current()
	add_readout(tr("STYLE TARGET"))
