extends GutTest

## Rollback of a landed bad release (docs/02:132): the `rollback` action
## applies the inverse of the last release that landed on the node — μ is
## restored and the error rate is cleared this very tick, matching the
## merged blue-green instant switch-back (docs/03:299).

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}

const BAD := {"name": "v2.2-bad", "cpu_reduction": 0.3, "error_rate": 0.4}


func _graph() -> Design:
	# App S = μ 300 × 2 servers → capacity 600 ≫ rate 400: no drops, so
	# every errored request is the release's 40% rate. db is the sink: an
	# App with nothing downstream counts its traffic as errors.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_rollback_ends_big_bang_errors() -> void:
	# AC2: a landed bad release hurts until rollback ends the errors.
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	sim.step()  # tick 0: clean
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "big_bang",
		"release": BAD})
	var s: Snapshot = sim.step()  # tick 1: release landed on app
	assert_almost_eq(float(s.nodes["app"]["errored"]), 160.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.4, 0.0001)
	sim.queue_action({"kind": "rollback", "node": "app"})
	s = sim.step()  # tick 2: the undo lands this tick, instant (docs/03:299)
	assert_almost_eq(float(s.nodes["app"]["errored"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_eq(sim.action_log.size(), 2)


func test_rollback_after_rolling_deploy() -> void:
	# The rolling deploy lands its release through the same choke point,
	# so rollback works after the deploy Operation is long gone.
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "rolling",
		"batch": 2, "release": BAD})  # batch clamps to the 2-server pool
	var s: Snapshot = sim.step()  # one 65-tick window: lands at tick 66
	for _i in range(66):
		s = sim.step()
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.4, 0.0001)
	sim.queue_action({"kind": "rollback", "node": "app"})
	s = sim.step()
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)


func test_rollback_is_log_only_when_nothing_landed() -> void:
	# Nothing live, nothing landed: the action stays in action_log and
	# changes nothing — a second one is log-only too.
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "rollback", "node": "app"})
	var s: Snapshot = sim.step()
	assert_true(sim.operations.is_empty())
	assert_eq(sim.action_log.size(), 1)
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	sim.queue_action({"kind": "rollback", "node": "app"})
	s = sim.step()
	assert_eq(sim.action_log.size(), 2)
	assert_true(sim.operations.is_empty())
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)


func test_rollback_after_remove_is_refused() -> void:
	# A removed node is no longer in the live design: rollback is refused
	# with a reason at queue time (AC2) instead of reaching action_log,
	# and it never reaches for the erased node (crash regression).
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "big_bang",
		"release": BAD})
	var s: Snapshot = sim.step()  # tick 1: v2.2-bad lands on app
	assert_almost_eq(float(s.nodes["app"]["errored"]), 160.0, 0.0001)
	sim.queue_action({"kind": "remove", "node": "app"})
	s = sim.step()  # tick 2: remove lands in start(), app is gone
	assert_false(s.nodes.has("app"))
	var reason: String = sim.queue_action({"kind": "rollback", "node": "app"})
	assert_eq(reason, "Unknown node")
	s = sim.step()  # tick 3: refused → never logged, no crash
	assert_eq(sim.action_log.size(), 2)
	assert_true(sim.operations.is_empty())
	assert_false(s.nodes.has("app"))
