extends GutTest


func test_web_preset_is_single_threaded() -> void:
	var config := ConfigFile.new()
	assert_eq(config.load("res://export_presets.cfg"), OK)
	assert_eq(config.get_value("preset.0", "platform"), "Web")
	assert_eq(config.get_value("preset.0", "export_path"), "build/web/index.html")
	assert_false(config.get_value("preset.0.options", "variant/thread_support"))


func test_main_scene_loads() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: Node = add_child_autofree(load(path).instantiate())
	assert_true(scene is Control)
