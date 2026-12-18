extends GutTest

## Blue-green deploy (docs/03:299, docs/02:129): a second pool is billed at
## full cost while the old one keeps serving (2× fleet cost, capacity never
## dips — AC1), then the LB moves 100% of traffic to it in one tick (AC2).
## The old pool retires after the bake window and the cost drops back to 1×.

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _two_server_app() -> Design:
	# App S = $50/month × 2 servers → burn 100/600 per tick (client free),
	# capacity 2 × μ 300 = 600.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_edge("client", "app")
	return d


func test_blue_green_doubles_cost_and_switches_in_one_tick() -> void:
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: no action yet, burn 1×
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	var prev: float = s.cash
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "blue_green",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	s = sim.step()  # tick 1: op live, green pool billed → fleet doubled (AC1)
	assert_eq(sim.operations.size(), 1)
	var op: Operation = sim.operations[0]
	assert_eq(op.kind, "deploy")
	assert_eq(op.phase, "booting")
	assert_eq(s.nodes["app"]["booting"], [65])  # ProvisionOperation.TOTAL_TICKS
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_almost_eq(prev - s.cash, 2.0 * 100.0 / 600.0, 0.0001)
	prev = s.cash
	for i in range(2, 66):  # ticks 2..65: 2× burn, capacity never dips (AC1)
		s = sim.step()
		assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001,
			"tick %d" % i)
		assert_almost_eq(prev - s.cash, 200.0 / 600.0, 0.0001, "tick %d" % i)
		prev = s.cash
	s = sim.step()  # tick 66 (_switch_at): the release lands in one tick (AC2)
	assert_eq(op.phase, "switched")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0, 0.0001)
	assert_almost_eq(prev - s.cash, 200.0 / 600.0, 0.0001)  # both pools paid
	prev = s.cash
	for i in range(67, 96):  # ticks 67..95: bake window, old pool still paid
		s = sim.step()
		assert_almost_eq(prev - s.cash, 200.0 / 600.0, 0.0001, "tick %d" % i)
		prev = s.cash
	s = sim.step()  # tick 96 (_retire_at): old pool retires, cost back to 1×
	assert_true(sim.operations.is_empty())
	assert_eq(op.phase, "in_rotation")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0, 0.0001)
	assert_almost_eq(prev - s.cash, 100.0 / 600.0, 0.0001)
	# Total: tick 0 at 1×, ticks 1..95 at 2×, tick 96 back at 1× (AC1).
	assert_almost_eq(s.cash, 1000.0 - (100.0 + 95.0 * 200.0 + 100.0) / 600.0,
		0.0001)


func test_rollback_after_switch() -> void:
	# docs/03:299 "Rollback = switch back": while the old pool has not
	# retired, traffic returns to the old release in one tick (AC2) and
	# the green pool stops paying.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "blue_green",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	for i in range(1, 66):  # ticks 1..65: booting, old pool serves
		s = sim.step()
	var op: Operation = sim.operations[0]
	s = sim.step()  # tick 66 (_switch_at): release lands, 100% green
	assert_eq(op.phase, "switched")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0, 0.0001)
	for i in range(67, 71):  # ticks 67..70: bake window
		s = sim.step()
	var prev: float = s.cash  # cash at tick 70
	sim.queue_action({"kind": "rollback", "node": "app"})
	s = sim.step()  # tick 71: switch back in this single tick (AC2)
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_true(sim.operations.is_empty())
	assert_eq(op.phase, "rolled_back")
	assert_almost_eq(prev - s.cash, 100.0 / 600.0, 0.0001)  # green refunded
	prev = s.cash
	for i in range(72, 101):  # old pool never retired; 1× burn, no double refund
		s = sim.step()
		assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001,
			"tick %d" % i)
		assert_almost_eq(prev - s.cash, 100.0 / 600.0, 0.0001, "tick %d" % i)
		prev = s.cash


func test_rollback_during_boot() -> void:
	# Before the switch the release was never applied: rollback just stops
	# paying for the green pool and cancels; traffic never left the old pool.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "blue_green",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	for i in range(1, 6):  # ticks 1..5: booting, green pool billed
		s = sim.step()
	var op: Operation = sim.operations[0]
	assert_eq(op.phase, "booting")
	sim.queue_action({"kind": "rollback", "node": "app"})
	s = sim.step()  # tick 6: op gone, green refunded, rho never moved
	assert_true(sim.operations.is_empty())
	assert_eq(op.phase, "rolled_back")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	var prev: float = s.cash
	for i in range(7, 71):  # 1× burn forever; old pool still serves
		s = sim.step()
		assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001,
			"tick %d" % i)
		assert_almost_eq(prev - s.cash, 100.0 / 600.0, 0.0001, "tick %d" % i)
		prev = s.cash


func test_rollback_after_retire_undoes_the_landed_release() -> void:
	# The old pool retired, but a landed release is still a landed release
	# (docs/02:132): the undo applies to the current pool this tick, the
	# action stays logged (replay-safe) and no cost changes.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "blue_green",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	for i in range(1, 98):  # through tick 97: switched at 66, retired at 96
		s = sim.step()
	assert_true(sim.operations.is_empty())
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0, 0.0001)
	var log_len: int = sim.action_log.size()
	var prev: float = s.cash
	sim.queue_action({"kind": "rollback", "node": "app"})
	s = sim.step()  # the landed release's undo lands this tick
	assert_eq(sim.action_log.size(), log_len + 1)
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_almost_eq(prev - s.cash, 100.0 / 600.0, 0.0001)


func test_blue_green_cancelled_refunds() -> void:
	# Node removed mid-deploy: on_cancelled + the remove_node_now bucket
	# guard leave no double refund and raise no error.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0
	var prev: float = s.cash
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "blue_green",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	for i in range(1, 4):  # ticks 1..3: both pools billed (2×)
		s = sim.step()
		assert_almost_eq(prev - s.cash, 200.0 / 600.0, 0.0001, "tick %d" % i)
		prev = s.cash
	sim.queue_action({"kind": "remove", "node": "app"})
	s = sim.step()  # tick 4: app gone; the op is cancelled, burn stops
	assert_true(sim.operations.is_empty())
	assert_almost_eq(prev - s.cash, 0.0, 0.0001)
	prev = s.cash
	s = sim.step()  # tick 5: still nothing billed for the app
	assert_almost_eq(prev - s.cash, 0.0, 0.0001)
