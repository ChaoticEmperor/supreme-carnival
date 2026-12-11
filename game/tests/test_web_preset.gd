extends GutTest
## Guards the "Web" export preset, which builds the browser test version.

const PRESETS_PATH: String = "res://export_presets.cfg"
const SECTION: String = "preset.2"

var _presets: ConfigFile


func before_all() -> void:
	_presets = ConfigFile.new()
	assert_eq(_presets.load(PRESETS_PATH), OK, "export_presets.cfg can be read")


func test_web_preset_exists() -> void:
	assert_eq(_presets.get_value(SECTION, "name", ""), "Web")
	assert_eq(_presets.get_value(SECTION, "platform", ""), "Web")


func test_web_preset_needs_no_special_server_headers() -> void:
	# GitHub Pages cannot send the headers a threaded web build needs.
	assert_false(_presets.get_value(SECTION + ".options", "variant/thread_support", true))


func test_web_preset_leaves_tests_and_gut_out() -> void:
	var filter: String = _presets.get_value(SECTION, "exclude_filter", "")
	assert_string_contains(filter, "tests/*")
	assert_string_contains(filter, "addons/gut/*")
