extends GutTest

## Sourdough slice data + pass check: traffic climbs 200 -> 800 req/s over
## 600 ticks. One App S (300 req/s) saturates at t=100 and breaks the p99
## target; three Apps (900 req/s) hold every 10-tick window. DB M carries
## the peak's 800 * 1.2 = 960 units of its 1200.

const LEVEL_PATH := "res://data/levels/sourdough_slice.json"


func _level() -> Dictionary:
	var f := FileAccess.open(LEVEL_PATH, FileAccess.READ)
	assert_not_null(f, "slice level loads from %s" % LEVEL_PATH)
	var level: Dictionary = JSON.parse_string(f.get_as_text())
	assert_eq(int(level["length"]), 600)
	assert_eq(float(level["read_share"]), 0.9)
	assert_eq(float(level["curve"][0][1]), 200.0)
	assert_eq(float(level["curve"][-1][1]), 800.0)
	assert_true((level["targets"] as Dictionary).has("p99_ms"))
	assert_true((level["targets"] as Dictionary).has("error_rate"))
	return level


func _design(app_count: int) -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": app_count})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func _snaps(sim: Simulator, level: Dictionary) -> Array:
	var snaps: Array = []
	for t in range(int(level["length"])):
		snaps.append(sim.step())
	return snaps


func test_one_app_fails() -> void:
	var level := _level()
	var sim := Simulator.new(_design(1), level, 12345)
	var res: Dictionary = SliceResult.evaluate(_snaps(sim, level), level)
	assert_false(bool(res["passed"]))
	assert_string_contains(str(res["reason"]), "p99")


func test_three_apps_pass() -> void:
	var lv := _level()
	var sim := Simulator.new(_design(3), lv, 12345)
	var res: Dictionary = SliceResult.evaluate(_snaps(sim, lv), lv)
	assert_true(bool(res["passed"]), str(res["reason"]))


func test_one_app_scaled_in_time_passes() -> void:
	# Two extra servers ordered at t=0 boot by t=60, before the curve
	# outgrows one App S's 300 req/s at t=100.
	var lv := _level()
	var sim := Simulator.new(_design(1), lv, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	sim.queue_action({"kind": "add_app", "node": "app"})
	var res: Dictionary = SliceResult.evaluate(_snaps(sim, lv), lv)
	assert_true(bool(res["passed"]), str(res["reason"]))
