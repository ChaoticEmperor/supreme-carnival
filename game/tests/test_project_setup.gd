extends GutTest
## Guards the project and Android export settings that the build plan fixes.
## If one of these fails, a setting was changed by accident (or on purpose:
## then update docs/DECISIONS.md and this test together).

const PRESETS_PATH: String = "res://export_presets.cfg"
const PRESET_NAMES: PackedStringArray = ["Android", "Android APK"]
const FORMAT_APK: int = 0
const FORMAT_AAB: int = 1
## Godot 4.8 refuses anything lower ("needed by the Godot library").
const LOWEST_MIN_SDK_GODOT_ALLOWS: int = 24
## The owner chose Android 10 (API 29), so every phone runs the Mobile renderer.
const MIN_SDK: String = "29"
const PACKAGE_NAME: String = "com.davidson.game.one"
const TARGET_SDK: String = "36"

var _presets: ConfigFile


func before_all() -> void:
	_presets = ConfigFile.new()
	var err: Error = _presets.load(PRESETS_PATH)
	assert_eq(err, OK, "export_presets.cfg can be read")


func test_renderer_is_mobile() -> void:
	assert_eq(_setting("rendering/renderer/rendering_method"), "mobile")
	assert_eq(_setting("rendering/renderer/rendering_method.mobile"), "mobile")


func test_phone_orientation_is_landscape() -> void:
	assert_eq(_setting("display/window/handheld/orientation"),
			DisplayServer.SCREEN_LANDSCAPE)


func test_screen_stretch_settings() -> void:
	assert_eq(_setting("display/window/stretch/mode"), "canvas_items",
			"the label and menus scale with the phone's screen")
	assert_eq(_setting("display/window/stretch/aspect"), "expand",
			"wide phones get more view, not black bars")


func test_physics_engine_is_jolt() -> void:
	assert_eq(_setting("physics/3d/physics_engine"), "Jolt Physics")


func test_android_texture_formats_are_imported() -> void:
	assert_true(_setting("rendering/textures/vram_compression/import_etc2_astc"),
			"ETC2/ASTC import is needed for every Android export")


func test_movement_is_smoothed_between_physics_steps() -> void:
	# Without this, moving things look blurred on phones that draw 90 or 120 frames a second.
	assert_true(_setting("physics/common/physics_interpolation"))


func test_main_scene_exists() -> void:
	var main_scene: String = _setting("application/run/main_scene")
	assert_ne(main_scene, "", "a main scene is set")
	assert_true(ResourceLoader.exists(main_scene), "the main scene file exists")


func test_untyped_gdscript_is_an_error() -> void:
	assert_eq(_setting("debug/gdscript/warnings/untyped_declaration"), 2,
			"code without static types must not load")


func test_both_android_presets_exist() -> void:
	for preset_name: String in PRESET_NAMES:
		var section: String = _section_of(preset_name)
		assert_ne(section, "", "preset '%s' exists" % preset_name)
		if section != "":
			assert_eq(_presets.get_value(section, "platform", ""), "Android")


func test_bundle_and_apk_formats() -> void:
	assert_eq(_option("Android", "gradle_build/export_format"), FORMAT_AAB,
			"'Android' builds an app bundle (.aab) for Play")
	assert_eq(_option("Android APK", "gradle_build/export_format"), FORMAT_APK,
			"'Android APK' builds an .apk for the test phone")


func test_presets_follow_the_plan() -> void:
	for preset_name: String in PRESET_NAMES:
		assert_true(_option(preset_name, "gradle_build/use_gradle_build"), "Gradle build on")
		assert_true(_option(preset_name, "architectures/arm64-v8a"), "arm64-v8a on")
		assert_false(_option(preset_name, "architectures/armeabi-v7a"), "armeabi-v7a off")
		assert_false(_option(preset_name, "architectures/x86"), "x86 off")
		assert_false(_option(preset_name, "architectures/x86_64"), "x86_64 off")
		assert_eq(_option(preset_name, "gradle_build/target_sdk"), TARGET_SDK)
		var min_sdk: String = _option(preset_name, "gradle_build/min_sdk")
		assert_true(min_sdk.is_valid_int(), "minimum API is written out, not left to a default")
		assert_between(min_sdk.to_int(), LOWEST_MIN_SDK_GODOT_ALLOWS, TARGET_SDK.to_int())
		assert_eq(min_sdk, MIN_SDK, "minimum API is the one the owner chose")
		assert_eq(_option(preset_name, "package/unique_name"), PACKAGE_NAME, "package name is the one the owner chose")


func test_presets_can_be_installed_and_share_one_package_name() -> void:
	var names: Array[String] = []
	for preset_name: String in PRESET_NAMES:
		assert_true(_option(preset_name, "package/signed"),
				"signed, or the phone and Google Play refuse it")
		assert_gt(int(_option(preset_name, "version/code")), 0, "version code starts at 1")
		names.append(str(_option(preset_name, "package/unique_name")))
	assert_ne(names[0], "", "a package name is set")
	assert_eq(names[0], names[1], "the phone build and the Play build are the same app")


func test_presets_leave_tests_and_gut_out_of_the_game() -> void:
	for preset_name: String in PRESET_NAMES:
		var exclude: String = _presets.get_value(_section_of(preset_name), "exclude_filter", "")
		assert_string_contains(exclude, "tests/*")
		assert_string_contains(exclude, "addons/gut/*")


func test_presets_hold_no_signing_secrets() -> void:
	for section: String in _presets.get_sections():
		for key: String in _presets.get_section_keys(section):
			var lowered: String = key.to_lower()
			if lowered.contains("keystore") or lowered.contains("password"):
				# The value itself is never shown, so a secret cannot end up in a log.
				var is_empty: bool = str(_presets.get_value(section, key)) == ""
				assert_true(is_empty,
						"%s / %s must stay empty; signing comes from environment variables"
						% [section, key])
	pass_test("export_presets.cfg was checked for keystore paths and passwords")


func _setting(setting_name: String) -> Variant:
	return ProjectSettings.get_setting(setting_name)


func _section_of(preset_name: String) -> String:
	for section: String in _presets.get_sections():
		if section.ends_with(".options") or not section.begins_with("preset."):
			continue
		if _presets.get_value(section, "name", "") == preset_name:
			return section
	return ""


func _option(preset_name: String, option: String) -> Variant:
	return _presets.get_value(_section_of(preset_name) + ".options", option)
