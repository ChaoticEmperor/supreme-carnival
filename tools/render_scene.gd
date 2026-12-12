extends SceneTree
## Runs one scene of the game for a few frames, saves what the screen shows, and prints
## how much the frame cost: draw calls and triangles. Run from the repository's top:
##   xvfb-run -a godot --path game --rendering-driver opengl3 --resolution 1830x824 \
##       -s tools/render_scene.gd -- <res://scene.tscn> <out.png> [property=number ...]
## A property=number pair sets an exported number on the scene's top node before it starts.
## It needs a screen (or a virtual one, xvfb-run). Here that draws with the
## Compatibility renderer (as the web build does), not the phone's Mobile renderer.

var _frames: int = 0
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[1]
	var scene: Node = (load(args[0]) as PackedScene).instantiate()
	for index: int in range(2, args.size()):
		scene.set(args[index].get_slice("=", 0), args[index].get_slice("=", 1).to_float())
	root.add_child(scene)
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frames += 1
	if _frames < 12:
		return
	var saved: Error = root.get_texture().get_image().save_png(_out)
	print("scene picture %s: %s" % [_out, error_string(saved)])
	print("draw calls: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	print("triangles: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	print("objects: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	quit()
