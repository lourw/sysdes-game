extends GutTest

## Level-scheduled crash/degrade events (docs/03 §7): Events answers
## "capacity scale of node X at tick T", and Simulator.step() applies it
## before the forward pass. Crash = capacity 0 (inbound traffic errors),
## degrade = capacity × factor.

const CRASH_LEVEL := {
	"curve": [[0, 100.0], [300, 100.0]],
	"read_share": 1.0,
	"events": [{"kind": "crash", "node": "db", "at": 5, "duration": 10}],
}


func _one_app() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_scale_windows() -> void:
	var ev := Events.new({
		"events": [
			{"kind": "crash", "node": "db", "at": 5, "duration": 10},
			{"kind": "degrade", "node": "web", "at": 0, "duration": 3, "factor": 0.3},
		],
	})
	assert_eq(ev.scale("db", 4), 1.0)
	assert_eq(ev.scale("db", 5), 0.0)
	assert_eq(ev.scale("db", 14), 0.0)
	assert_eq(ev.scale("db", 15), 1.0)
	assert_eq(ev.scale("web", 0), 0.3)
	assert_eq(ev.scale("web", 2), 0.3)
	assert_eq(ev.scale("web", 3), 1.0)
	assert_eq(ev.scale("other", 6), 1.0)


func test_malformed_events_ignored() -> void:
	var ev := Events.new({
		"events": [
			{"kind": "meteor", "node": "db", "at": 0, "duration": 5},
			{"kind": "crash", "at": 0, "duration": 5},
			{"kind": "crash", "node": "db", "at": 0, "duration": 0},
			{"kind": "degrade", "node": "db", "at": 0, "duration": 5, "factor": 1.5},
			"a bare String entry",
		],
	})
	assert_eq(ev.scale("db", 0), 1.0)
	assert_eq(ev.scale("db", 3), 1.0)


func test_crash_errors_then_recovers() -> void:
	var sim := Simulator.new(_one_app(), CRASH_LEVEL, 12345)
	# 100 req/s in, read_share 1.0 → the db takes 100 units/s.
	var s: Snapshot = sim.step()
	for i in 5:  # ticks 0-4: healthy
		assert_almost_eq(float(s.nodes["db"]["dropped"]), 0.0, 0.0001, "tick %d" % i)
		assert_almost_eq(s.error_rate, 0.0, 0.0001, "tick %d" % i)
		s = sim.step()
	for i in range(5, 15):  # ticks 5-14: db crashed, all 100 req/s drop
		assert_almost_eq(float(s.nodes["db"]["throughput"]), 0.0, 0.0001, "tick %d" % i)
		assert_almost_eq(s.error_rate, 1.0, 0.0001, "tick %d" % i)
		s = sim.step()
	# Tick 15: capacity back, everything flows again.
	assert_almost_eq(s.error_rate, 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["db"]["throughput"]), 100.0, 0.0001)


func test_healthy_follows_the_crash_window() -> void:
	# Snapshot honesty: nodes["id"]["healthy"] is false exactly while
	# the component is crashed — the window [5, 14] here.
	var sim := Simulator.new(_one_app(), CRASH_LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0
	for i in range(1, 5):
		s = sim.step()
	assert_true(bool(s.nodes["db"]["healthy"]), "healthy on tick 4")
	for i in range(5, 15):
		s = sim.step()
		assert_false(bool(s.nodes["db"]["healthy"]), "unhealthy on tick %d" % i)
		assert_true(bool(s.nodes["app"]["healthy"]),
			"the untouched app stays healthy on tick %d" % i)
	s = sim.step()  # tick 15: crash_ended revived the db
	assert_true(bool(s.nodes["db"]["healthy"]), "healthy again on tick 15")


func test_degrade_cuts_capacity() -> void:
	var level := {
		"curve": [[0, 100.0], [300, 100.0]],
		"read_share": 1.0,
		"events": [
			{"kind": "degrade", "node": "app", "at": 0, "duration": 10, "factor": 0.3},
		],
	}
	var sim := Simulator.new(_one_app(), level, 12345)
	# App S mu 300 → degraded capacity 90; 100 in means rho 100/90 and
	# backlog grows 10/tick while the window covers the tick.
	var s: Snapshot = sim.step()  # tick 0
	assert_almost_eq(float(s.nodes["app"]["rho"]), 100.0 / 90.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["backlog"]), 10.0, 0.0001)
	for i in range(1, 10):
		s = sim.step()
	assert_almost_eq(float(s.nodes["app"]["rho"]), 100.0 / 90.0, 0.0001)  # tick 9
	s = sim.step()  # tick 10: capacity back to 300, backlog drains
	assert_almost_eq(float(s.nodes["app"]["rho"]), 100.0 / 300.0, 0.0001)
