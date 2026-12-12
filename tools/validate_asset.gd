extends SceneTree
## Checks built models against the project's rules. Run through tools/validate_asset.sh.
##
## For every model it reads Sculta's report (build/asset_reports/<name>.json), the
## spec (art_src/specs/<name>.md), the model file (art_out/<name>.glb) and the
## palette (art_src/lib/palette.sculta), and prints one line per check that fails.

const CATEGORIES: PackedStringArray = ["prop", "bld", "kit", "chr", "wpn", "pick", "env", "ref"]
## The model file stores colours in linear light in 256 steps; allow a step and a half.
const COLOUR_TOLERANCE: float = 1.5 / 255.0
const DEFAULT_SIZE_TOLERANCE: float = 0.02

var _root: String = ""
var _palette: Array[Color] = []
var _problems: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_root = args[0]
	_palette = read_palette(FileAccess.get_file_as_string(_root + "/art_src/lib/palette.sculta"))
	var failed: int = 0
	for index: int in range(1, args.size()):
		_problems = 0
		_check(args[index])
		if _problems == 0:
			print("  valid   %s" % args[index])
		else:
			failed += 1
	quit(1 if failed > 0 else 0)


## The colours of the palette file: every line of the form "def pal_x() = (r, g, b)".
static func read_palette(text: String) -> Array[Color]:
	var colours: Array[Color] = []
	var pattern: RegEx = RegEx.create_from_string("(?m)^def pal_\\w+\\(\\) = \\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)")
	for found: RegExMatch in pattern.search_all(text):
		colours.append(Color(found.get_string(1).to_float(), found.get_string(2).to_float(), found.get_string(3).to_float()))
	return colours


## A "key: value" line from the spec's settings block, or "" if it is not there.
static func spec_value(spec: String, key: String) -> String:
	var pattern: RegEx = RegEx.create_from_string("(?m)^%s:\\s*(.+)$" % key)
	var found: RegExMatch = pattern.search(spec)
	return found.get_string(1).strip_edges() if found != null else ""


func _fail(name: String, what: String) -> void:
	_problems += 1
	printerr("  INVALID %s: %s" % [name, what])


func _check(name: String) -> void:
	var pieces: PackedStringArray = name.split("_")
	if pieces.size() < 2 or not CATEGORIES.has(pieces[0]) or name != name.to_lower():
		_fail(name, "the name must be category_name_variant in lower case, such as prop_crate_a (categories: %s)" % ", ".join(CATEGORIES))
	var report: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/build/asset_reports/%s.json" % [_root, name]))
	if not report is Dictionary or not (report as Dictionary).get("ok", false):
		_fail(name, "there is no good build report; build the model first")
		return
	var spec: String = FileAccess.get_file_as_string("%s/art_src/specs/%s.md" % [_root, name])
	var is_reference: bool = pieces[0] == "ref"
	if spec == "" and not is_reference:
		_fail(name, "the spec art_src/specs/%s.md is missing" % name)
	var triangles: int = 0
	var low: Vector3 = Vector3.INF
	var high: Vector3 = -Vector3.INF
	var parts: Dictionary = (report as Dictionary)["parts"]
	for part_name: String in parts:
		var part: Dictionary = parts[part_name]
		var visible: bool = part_name == name + "_mesh" or part_name.begins_with(name + "_mesh_")
		var helper: bool = part_name == name + "_colonly" or part_name == name + "_navmesh"
		if not visible and not helper:
			_fail(name, "the part %s must be named %s_mesh, %s_mesh_<piece>, %s_colonly or %s_navmesh" % [part_name, name, name, name, name])
		if not part["watertight"] or not part["consistent_winding"]:
			_fail(name, "the part %s is not a closed shape with its faces pointing outward" % part_name)
		# A spec may name parts that are several separate pieces on purpose
		# ("loose_parts: panes, frames"): all the windows of a house, say.
		var may_be_loose: bool = false
		for allowed: String in spec_value(spec, "loose_parts").split(",", false):
			may_be_loose = may_be_loose or part_name == "%s_mesh_%s" % [name, allowed.strip_edges()]
		if int(part["components"]) != 1 and not may_be_loose:
			_fail(name, "the part %s is made of %d loose pieces; it must be one" % [part_name, int(part["components"])])
		if int(part["degenerate_faces"]) > 0:
			_fail(name, "the part %s has %d faces with no area" % [part_name, int(part["degenerate_faces"])])
		if visible:
			triangles += int(part["tris"])
			var part_low: Array = part["bbox_min"]
			var part_high: Array = part["bbox_max"]
			low = low.min(Vector3(part_low[0], part_low[1], part_low[2]))
			high = high.max(Vector3(part_high[0], part_high[1], part_high[2]))
	if triangles == 0:
		_fail(name, "there is no visible part named %s_mesh" % name)
		return
	var size: Vector3 = high - low
	var summary: FileAccess = FileAccess.open("%s/build/asset_reports/%s.txt" % [_root, name], FileAccess.WRITE)
	summary.store_string("tris=%d\nsize=%.2f x %.2f x %.2f\nparts=%d\n" % [triangles, size.x, size.y, size.z, parts.size()])
	summary.close()
	if not is_reference:
		_check_spec(name, spec, triangles, low, high)
	_check_colours(name, spec_value(spec, "colours") == "shaded")


func _check_spec(name: String, spec: String, triangles: int, low: Vector3, high: Vector3) -> void:
	var budget: String = spec_value(spec, "tris_max")
	if budget == "":
		_fail(name, "the spec has no line 'tris_max: <number>'")
	elif triangles > budget.to_int():
		_fail(name, "%d triangles, but the spec allows %d" % [triangles, budget.to_int()])
	var tolerance_text: String = spec_value(spec, "size_tolerance")
	var tolerance: float = tolerance_text.to_float() if tolerance_text != "" else DEFAULT_SIZE_TOLERANCE
	var wanted: PackedStringArray = spec_value(spec, "size").split("x")
	var size: Vector3 = high - low
	if wanted.size() != 3:
		_fail(name, "the spec has no line 'size: <width> x <depth> x <height>'")
	else:
		var want: Vector3 = Vector3(wanted[0].to_float(), wanted[1].to_float(), wanted[2].to_float())
		if maxf(maxf(absf(size.x - want.x), absf(size.y - want.y)), absf(size.z - want.z)) > tolerance:
			_fail(name, "size is %.2f x %.2f x %.2f metres, but the spec says %.2f x %.2f x %.2f" % [size.x, size.y, size.z, want.x, want.y, want.z])
	# Where the origin must be: "base" (bottom centre, the default), "corner", "grip"
	# (a carried thing: the origin is where it is held, at its lowest point), or "foot"
	# (a leaning thing such as a palm: the origin is where it stands, under some part of it).
	var origin: String = spec_value(spec, "origin")
	if absf(low.z) > tolerance:
		_fail(name, "the model does not stand on the ground: its lowest point is at %.2f metres" % low.z)
	if origin == "corner":
		if absf(low.x) > tolerance or absf(low.y) > tolerance:
			_fail(name, "the origin must be the bottom-left corner, but the model starts at (%.2f, %.2f)" % [low.x, low.y])
	elif origin == "grip" or origin == "foot":
		if low.x > tolerance or high.x < -tolerance or low.y > tolerance or high.y < -tolerance:
			_fail(name, "the origin must lie under the model, but the model spans x %.2f to %.2f and y %.2f to %.2f" % [low.x, high.x, low.y, high.y])
	elif absf(low.x + high.x) > tolerance * 2.0 or absf(low.y + high.y) > tolerance * 2.0:
		_fail(name, "the origin must be the bottom centre, but the model's centre is at (%.2f, %.2f)" % [(low.x + high.x) / 2.0, (low.y + high.y) / 2.0])


## Every corner of every visible face must carry a palette colour.
## A spec that says "colours: shaded" may darken and fade its palette colours
## (baked shading), so only missing and plain white colours are faults there.
func _check_colours(name: String, shaded: bool = false) -> void:
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	if document.append_from_file("%s/art_out/%s.glb" % [_root, name], state) != OK:
		_fail(name, "the model file art_out/%s.glb cannot be read" % name)
		return
	var scene: Node = document.generate_scene(state)
	for node: Node in scene.find_children("*", "ImporterMeshInstance3D", true, false) + scene.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).ends_with("_colonly") or String(node.name).ends_with("_navmesh"):
			continue
		var mesh: Variant = node.get("mesh")
		for surface: int in mesh.call("get_surface_count"):
			var arrays: Array = mesh.call("get_surface_arrays", surface) if mesh is ImporterMesh else mesh.call("surface_get_arrays", surface)
			var colours: Variant = arrays[Mesh.ARRAY_COLOR]
			if colours == null or (colours as PackedColorArray).is_empty():
				_fail(name, "the part %s has no vertex colours" % node.name)
				continue
			var strangers: Dictionary[Color, bool] = {}
			for stored: Color in colours as PackedColorArray:
				if (not shaded and not _in_palette(stored)) or (shaded and stored.is_equal_approx(Color.WHITE)):
					strangers[stored.linear_to_srgb()] = true
			for colour: Color in strangers:
				var hint: String = " (plain white means a face lost its colour: paint after the last add, cut or bevel)" if colour.is_equal_approx(Color.WHITE) else ""
				_fail(name, "the part %s uses the colour (%.2f, %.2f, %.2f), which is not in the palette%s" % [node.name, colour.r, colour.g, colour.b, hint])
	scene.free()


## True if a colour as stored in the model file is one of the palette's.
func _in_palette(colour: Color) -> bool:
	# The model file stores colours in linear light; the palette is written as seen on screen.
	for seen: Color in _palette:
		var known: Color = seen.srgb_to_linear()
		if absf(known.r - colour.r) < COLOUR_TOLERANCE and absf(known.g - colour.g) < COLOUR_TOLERANCE and absf(known.b - colour.b) < COLOUR_TOLERANCE:
			return true
	return false
