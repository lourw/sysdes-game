extends GutTest
## Autosave: Main writes the design to save_path on a timer and at launch,
## and restores it when the game loads again (page refresh). A missing,
## corrupt, wrong-version or empty save opens the normal starting canvas.

const PlayerInput := preload("res://tests/helpers/player_input.gd")
const SAVE_PATH := "user://test_autosave.json"


func _launch(m: Main) -> Button:
	return m.get_node("Launch") as Button


## Main with saving on: save_path must be set before the node enters the tree.
func _main_with_save() -> Main:
	var scene := load("res://game/main.tscn") as PackedScene
	var m := scene.instantiate() as Main
	m.save_path = SAVE_PATH
	add_child_autofree(m)
	return m


func _delete_save() -> void:
	var path: String = ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _write_save(text: String) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	assert_true(file != null, "the test can write its own save file")
	file.store_string(text)
	file.close()


func before_each() -> void:
	_delete_save()


func after_each() -> void:
	_delete_save()


## Build a design with real player input (palette clicks, port-to-port drags,
## a count click, a title-bar drag), let the autosave tick fire, reload, and
## find the same design on the canvas with Launch open.
func test_design_comes_back_after_a_reload() -> void:
	var m := _main_with_save()
	await wait_process_frames(3)
	PlayerInput.click_control(m.get_node("BuildView/Layout/Palette/app") as Button)
	PlayerInput.click_control(m.get_node("BuildView/Layout/Palette/db") as Button)
	await wait_process_frames(3)
	var graph := m.get_node("BuildView/Layout/Graph") as GraphEdit
	var client := graph.get_node("client_1") as ComponentNode
	var app := graph.get_node("app_1") as ComponentNode
	var db := graph.get_node("db_1") as ComponentNode

	# Wire client -> app -> db by dragging port to port.
	PlayerInput.drag(get_viewport(),
		client.global_position + client.get_output_port_position(0),
		app.global_position + app.get_input_port_position(0))
	await wait_process_frames(2)
	PlayerInput.drag(get_viewport(),
		app.global_position + app.get_output_port_position(0),
		db.global_position + db.get_input_port_position(0))
	await wait_process_frames(2)
	assert_eq(m._build.design.edges.size(), 2, "the drags wired the design")

	# A real click on the app's + and a drag of the db by its title bar.
	PlayerInput.click_control(app.get_node("CountRow/Plus") as Button)
	var grab := db.global_position + Vector2(30.0, 10.0)
	PlayerInput.drag(get_viewport(), grab, grab + Vector2(240.0, 80.0))
	await wait_process_frames(2)

	var saved: Dictionary = m._build.design.to_dict()
	await wait_seconds(0.75)  # longer than the 0.5 s autosave tick
	assert_true(FileAccess.file_exists(SAVE_PATH), "the autosave wrote the file")
	m.free()

	var m2 := _main_with_save()
	await wait_process_frames(3)
	# Compare through JSON on both sides: this parser reads every number as a
	# float, so raw file text and to_dict() would differ on int-vs-float alone.
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var restored: Dictionary = JSON.parse_string(DesignStore.encode(m2._build.design))
	assert_eq(parsed, restored,
		"the file holds the design the reload draws")
	assert_eq(m2._build.design.nodes.size(), int(saved["nodes"].size()),
		"the reload has every saved node")
	var app2 := m2.get_node("BuildView/Layout/Graph/app_1") as ComponentNode
	assert_not_null(app2, "the saved app is back on the canvas")
	assert_eq((app2.get_node("CountRow/Count") as Label).text, "2",
		"the app keeps its edited count")
	assert_false(_launch(m2).disabled,
		"Launch is enabled: the restored design has a client->db path")


## A corrupt file and a valid-but-empty save both fall back to the starting
## canvas: one client, no wires.
func test_bad_or_empty_save_opens_the_starting_canvas() -> void:
	_write_save("not json")
	var m := _main_with_save()
	assert_eq(m._build.design.nodes.size(), 1,
		"a corrupt save still starts with just the client")
	assert_true(m._build.design.nodes.has("client_1"), "the client is client_1")
	assert_eq(m._build.design.edges.size(), 0, "no wires come from a corrupt save")
	m.free()

	_write_save(JSON.stringify({"version": 1, "nodes": {}, "edges": []}))
	var m2 := _main_with_save()
	assert_eq(m2._build.design.nodes.size(), 1,
		"an empty save also starts with just the client")
	assert_true(m2._build.design.nodes.has("client_1"), "the client is client_1")
	assert_eq(m2._build.design.edges.size(), 0, "an empty save has no wires")


## AC3: a Main nobody points at a path must never touch a save, so tests
## running it cannot overwrite a player's design.
func test_saving_is_off_by_default_in_tests() -> void:
	var scene := load("res://game/main.tscn") as PackedScene
	var m := scene.instantiate() as Main
	add_child_autofree(m)
	await wait_seconds(0.75)
	assert_eq(m.save_path, "", "a headless Main defaults to no save path")
	assert_false(FileAccess.file_exists(SAVE_PATH),
		"a Main with no path writes no save file")
