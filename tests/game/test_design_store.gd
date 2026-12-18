extends GutTest

const SAVE_PATH := "user://test_design_store.json"


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _design() -> Design:
	var d := Design.new()
	d.add_node("lb_1", "lb")
	d.add_node("app_1", "app", {"count": 3, "position": [310.5, -40.0]})
	d.add_edge("lb_1", "app_1")
	return d


func _write_raw(text: String) -> void:
	assert_true(DesignStore.write(SAVE_PATH, text), "raw text written")


func test_design_survives_a_round_trip() -> void:
	var d := _design()
	assert_true(DesignStore.write(SAVE_PATH, DesignStore.encode(d)), "write succeeds")
	var loaded: Design = DesignStore.read(SAVE_PATH)
	assert_ne(loaded, null, "a valid file reads back")
	if loaded == null:
		return
	assert_eq(loaded.nodes.keys(), d.nodes.keys(), "ids come back in the same order")
	assert_eq(int(loaded.nodes["app_1"]["count"]), 3, "count survives")
	var pos: Array = loaded.nodes["app_1"]["position"]
	assert_eq(float(pos[0]), 310.5, "position x survives")
	assert_eq(float(pos[1]), -40.0, "position y survives")
	assert_eq(loaded.edges, d.edges, "edges survive")


func test_unusable_files_read_as_null() -> void:
	assert_eq(DesignStore.read(SAVE_PATH), null, "missing file reads as null")

	_write_raw("{oops")
	assert_eq(DesignStore.read(SAVE_PATH), null, "corrupt json reads as null")

	_write_raw("[]")
	assert_eq(DesignStore.read(SAVE_PATH), null, "non-dict root reads as null")

	_write_raw(JSON.stringify({"version": 2, "nodes": {}, "edges": []}))
	assert_eq(DesignStore.read(SAVE_PATH), null, "wrong version reads as null")

	_write_raw(JSON.stringify({"version": 1, "nodes": {
		"a": {"count": 1, "position": [0.0, 0.0]}}, "edges": []}))
	assert_eq(DesignStore.read(SAVE_PATH), null, "node without a type reads as null")

	_write_raw(JSON.stringify({"version": 1, "nodes": {
		"a": {"type": "client", "count": 1, "position": [0.0, 0.0]}},
		"edges": [["a", "ghost"]]}))
	assert_eq(DesignStore.read(SAVE_PATH), null, "edge to an unknown node reads as null")
