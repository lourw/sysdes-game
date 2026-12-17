extends GutTest


func test_load_file_typed() -> void:
	var lv: Level = Level.load_file("res://data/levels/sourdough_slice.json")
	assert_not_null(lv, "level loads from file")
	assert_eq(lv.id, "sourdough_slice")
	assert_eq(lv.length, 600)
	assert_eq(lv.read_share, 0.9)
	assert_eq(float(lv.curve[0][1]), 200.0)
	assert_true(lv.targets.has("p99_ms"))


func test_defaults_from_minimal_dict() -> void:
	var lv: Level = Level.from_dict({
		"id": "x", "length": 1, "curve": [[0, 1.0]], "targets": {}, "name": "x",
	})
	assert_eq(lv.noise, 0.0)
	assert_eq(lv.forecast, "")
	assert_true(lv.palette.is_empty())
	assert_eq(lv.ticks_per_month, INF)
