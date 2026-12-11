extends GutTest
## Loads every script, scene and resource file of the game, so that a file
## nothing uses yet is still checked: static types, syntax, and links to
## scripts that no longer exist. Add-ons and Godot's own folders are left out.

const START_FOLDER: String = "res://"
const SKIPPED_FOLDERS: PackedStringArray = ["res://addons", "res://.godot", "res://android"]
const CHECKED_ENDINGS: PackedStringArray = ["gd", "tscn", "tres"]


func test_every_script_scene_and_resource_loads() -> void:
	var paths: PackedStringArray = files_under(START_FOLDER)
	assert_gt(paths.size(), 0, "there are files to check")
	for path: String in paths:
		var problem: String = problem_with(path)
		if problem == "":
			pass_test("%s loads" % path)
		else:
			fail_test(problem)


func test_the_walk_finds_the_game_and_skips_add_ons() -> void:
	var paths: PackedStringArray = files_under(START_FOLDER)
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_has(paths, main_scene, "the main scene is checked")
	assert_has(paths, get_script().resource_path, "test scripts are checked too")
	for path: String in paths:
		assert_false(path.begins_with("res://addons/"), "%s is an add-on" % path)


## Says in plain words what is wrong with one file, or "" when it is fine.
func problem_with(path: String) -> String:
	var missing: String = _first_missing_link(path)
	if missing != "":
		return "BROKEN FILE %s: it points at %s, which does not exist" % [path, missing]
	var resource: Resource = ResourceLoader.load(path)
	if resource == null:
		return "BROKEN FILE %s: Godot cannot load it (Godot's own error message is in the log)" % path
	var scripts: Array[Script] = []
	if resource is Script:
		scripts.append(resource as Script)
	elif resource is PackedScene:
		scripts.append_array(_scripts_in_scene(resource as PackedScene))
	elif resource.get_script() is Script:
		scripts.append(resource.get_script() as Script)
	for script: Script in scripts:
		if not script.can_instantiate() and not script.is_abstract():
			return "BROKEN SCRIPT in %s: a syntax mistake or a missing static type (Godot's own error message is in the log)" % path
	return ""


func files_under(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for folder_name: String in DirAccess.get_directories_at(folder):
		var sub_folder: String = folder.path_join(folder_name)
		if not SKIPPED_FOLDERS.has(sub_folder):
			found.append_array(files_under(sub_folder))
	for file_name: String in DirAccess.get_files_at(folder):
		if CHECKED_ENDINGS.has(file_name.get_extension()):
			found.append(folder.path_join(file_name))
	return found


## Scenes and resource files name the files they use. Godot loads a scene
## even when its script is gone, so the names are checked here.
func _first_missing_link(path: String) -> String:
	if path.get_extension() == "gd":
		return ""
	var link: RegEx = RegEx.create_from_string(
			"\\[ext_resource[^\\]\\n]*?(?:uid=\"([^\"]*)\"[^\\]\\n]*?)?path=\"([^\"]*)\"")
	for found: RegExMatch in link.search_all(FileAccess.get_file_as_string(path)):
		var uid: String = found.get_string(1)
		var known_uid: bool = uid != "" and ResourceUID.has_id(ResourceUID.text_to_id(uid))
		if not known_uid and not ResourceLoader.exists(found.get_string(2)):
			return found.get_string(2)
	return ""


func _scripts_in_scene(scene: PackedScene) -> Array[Script]:
	var scripts: Array[Script] = []
	var state: SceneState = scene.get_state()
	for node_index: int in state.get_node_count():
		for property_index: int in state.get_node_property_count(node_index):
			var value: Variant = state.get_node_property_value(node_index, property_index)
			if value is Script:
				scripts.append(value as Script)
	return scripts
