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


func test_scaled_in_time_passes() -> void:
	# Two App S carry the opening climb (rho <= 0.44 until rotation); the
	# third ordered at t=0 boots and passes its LB health check by t=65,
	# long before the curve outgrows two App S' 600 req/s at t=400.
	# (One App + orders at t=0 no longer fits: with the 65-tick boot the
	# window at t=60 peaks at 152 ms, over the 150 ms target.)
	var lv := _level()
	var sim := Simulator.new(_design(2), lv, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var res: Dictionary = SliceResult.evaluate(_snaps(sim, lv), lv)
	assert_true(bool(res["passed"]), str(res["reason"]))


func test_subscription_pays_on_billing_tick() -> void:
	# AC2 end to end: 120 subs x $5 x 100/600 = $100 lands at tick 99.
	# Running costs burn the same on ticks 97-99, so they cancel out of
	# the second difference of cash.
	var lv := _level()
	var sim := Simulator.new(_design(3), lv, 12345)
	var snaps: Array = _snaps(sim, lv)
	var s97: Snapshot = snaps[97]
	var s98: Snapshot = snaps[98]
	var s99: Snapshot = snaps[99]
	var second_diff: float = (s99.cash - s98.cash) - (s98.cash - s97.cash)
	assert_almost_eq(second_diff, 100.0, 0.0001)
