extends GutTest

## Live operations (docs/03 §7b): an action queued during a tick starts an
## Operation at the next step(); the Operation advances once per tick and
## drops out of sim.operations when done.

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9}


func _one_app() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_queued_action_starts_operation_next_tick() -> void:
	# AC1: queued before stepping → no op yet; after one step the op is
	# live, provision/booting, and the action is in the log at tick 0.
	var sim := Simulator.new(_one_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	assert_eq(sim.operations.size(), 0)  # queued, not started
	sim.step()
	assert_eq(sim.operations.size(), 1)
	var op: Operation = sim.operations[0]
	assert_eq(op.kind, "provision")
	assert_eq(op.phase, "booting")
	assert_eq(sim.action_log.size(), 1)
	assert_eq(int(sim.action_log[0][0]), 0)


func test_operation_advances_and_exits_when_done() -> void:
	# Queue before tick 0: ticks 0..64 keep the op alive with boot_remaining
	# counting 65→1 (60 boot + 5 health check); the step at tick 65 joins
	# the server and drops the op.
	var sim := Simulator.new(_one_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s: Snapshot = sim.step()  # tick 0
	assert_eq(s.nodes["app"]["booting"], [65])
	for i in range(1, 65):  # ticks 1..64: op alive, 65-i ticks left
		assert_eq(sim.operations.size(), 1, "tick %d" % i)
		var op: Operation = sim.operations[0]
		assert_eq(op.boot_remaining(sim), 65 - i, "tick %d" % i)
		s = sim.step()
	assert_eq(s.nodes["app"]["booting"], [1])
	s = sim.step()  # tick 65: op done, server joins the pool
	assert_eq(sim.operations.size(), 0)
	s = sim.step()  # tick 66 runs on 2 servers
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)


func test_provision_phases() -> void:
	# AC2 (docs/03:284 "booting" -> "health_check" -> "in_rotation"): the
	# server costs money from order time but carries traffic only after
	# the LB health check, i.e. it joins the pool at tick 60 + 5 = 65.
	var sim := Simulator.new(_one_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s: Snapshot = sim.step()  # tick 0: booting
	var op: Operation = sim.operations[0]
	assert_eq(op.phase, "booting")
	assert_eq(s.nodes["app"]["booting"], [65])
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001)
	for i in range(1, 60):  # ticks 1..59: still booting
		s = sim.step()
	assert_eq(op.phase, "booting")
	s = sim.step()  # tick 60: boot done, LB health check starts
	assert_eq(op.phase, "health_check")
	assert_eq(s.nodes["app"]["booting"], [5])
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001)  # no capacity yet
	for i in range(61, 65):  # ticks 61..64: health check counts down
		s = sim.step()
	assert_eq(s.nodes["app"]["booting"], [1])  # tick 64
	s = sim.step()  # tick 65: health check passed, joins the pool
	assert_true(sim.operations.is_empty())
	assert_eq(op.phase, "in_rotation")
	assert_eq(s.nodes["app"]["booting"], [])
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)


func test_provision_progress_monotonic() -> void:
	# progress never decreases and reaches 1.0 exactly at rotation (docs/03:285).
	var sim := Simulator.new(_one_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	sim.step()  # tick 0
	var op: Operation = sim.operations[0]  # RefCounted: stays alive after the sim drops it
	var p0: float = op.progress
	assert_eq(p0, 0.0)
	for i in range(1, 31):  # ticks 1..30
		sim.step()
	var p30: float = op.progress
	for i in range(31, 61):  # ticks 31..60
		sim.step()
	var p60: float = op.progress
	for i in range(61, 66):  # ticks 61..65: op finishes during this step
		sim.step()
	assert_eq(op.progress, 1.0)
	assert_lt(p0, p30)
	assert_lt(p30, p60)
	assert_lt(p60, op.progress)
