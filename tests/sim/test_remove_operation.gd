extends GutTest

## Remove node (docs/03 §7b): a queued remove action starts a one-tick
## Operation that deletes the node from the live design at action-apply
## time, so this tick's graph and costs exclude it (AC3).

const LEVEL := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _client_app() -> Design:
	# App S = $50/month → burn 50/600 per tick (client costs nothing).
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_edge("client", "app")
	return d


func test_remove_stops_cost_next_tick() -> void:
	# AC3: tick 0 burns the App's 50/600; the remove applies at tick 1,
	# so from that tick on nothing burns and the app leaves the snapshot.
	var sim := Simulator.new(_client_app(), LEVEL, 12345)
	var s0: Snapshot = sim.step()  # tick 0
	assert_almost_eq(s0.cash, 1000.0 - 50.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "remove", "node": "app"})
	var s1: Snapshot = sim.step()  # tick 1: node gone, cost stopped
	assert_false(s1.nodes.has("app"))
	assert_true(s1.nodes.has("client"))
	assert_true(sim.operations.is_empty())  # one-tick op exits at once
	assert_almost_eq(s1.cash, s0.cash, 0.0001)  # zero burn this tick
	assert_eq(sim.action_log.size(), 1)
	assert_eq(int(sim.action_log[0][0]), 1)
	var s2: Snapshot = sim.step()  # tick 2: still free
	assert_almost_eq(s2.cash, s1.cash, 0.0001)


func test_remove_cancels_booting_provision() -> void:
	# A booting server pays from order time; removing its node mid-boot
	# must un-bill it too, so both $50 charges stop at tick 1.
	var sim := Simulator.new(_client_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s0: Snapshot = sim.step()  # tick 0: base 50 + booting 50
	assert_almost_eq(s0.cash, 1000.0 - 100.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "remove", "node": "app"})
	var s1: Snapshot = sim.step()  # tick 1: both charges reversed
	assert_false(s1.nodes.has("app"))
	assert_true(sim.operations.is_empty())
	assert_almost_eq(s1.cash, s0.cash, 0.0001)
	var s2: Snapshot = sim.step()  # tick 2
	assert_almost_eq(s2.cash, s1.cash, 0.0001)


func test_remove_after_completed_provision_stops_all_cost() -> void:
	# A completed provision permanently added its server's cost to the
	# node while the design count stayed 1; removing the node must stop
	# that charge too, not leave a phantom burn (AC3).
	var sim := Simulator.new(_client_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s: Snapshot = sim.step()  # tick 0: base 50 + booting 50
	assert_almost_eq(s.cash, 1000.0 - 100.0 / 600.0, 0.0001)
	for i in range(65):  # ticks 1..65; the server joins rotation at 65
		s = sim.step()
	assert_true(sim.operations.is_empty())  # provision completed
	assert_almost_eq(s.cash, 1000.0 - 66.0 * 100.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "remove", "node": "app"})
	var nxt: Snapshot = sim.step()  # tick 66: node gone, all cost stopped
	assert_false(nxt.nodes.has("app"))
	assert_true(sim.operations.is_empty())
	assert_almost_eq(nxt.cash, s.cash, 0.0001)  # no $100/600 leak
	var s2: Snapshot = sim.step()  # tick 67: still free
	assert_almost_eq(s2.cash, nxt.cash, 0.0001)


func test_remove_unknown_node_is_refused() -> void:
	# AC2: every kind validates its node at queue time: a node outside the
	# live design is refused with a reason and never reaches action_log.
	var sim := Simulator.new(_client_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "remove", "node": "nope"})
	assert_eq(reason, "Unknown node")
	var s: Snapshot = sim.step()
	assert_true(sim.action_log.is_empty())
	assert_true(sim.operations.is_empty())
	assert_true(s.nodes.has("client"))
	assert_true(s.nodes.has("app"))


func test_run_leaves_the_callers_design_alone() -> void:
	# Regression (099): the run owns its design. A remove and a big-bang
	# config deploy mutate the run's copy, never the caller's object.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app_a", "app", {"size": "S"})
	d.add_node("app_b", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_node("cache", "cache", {"size": "S"})
	d.add_edge("client", "app_a")
	d.add_edge("client", "app_b")
	d.add_edge("app_a", "db")
	d.add_edge("app_b", "db")
	var before: String = JSON.stringify(d.to_dict())
	var sim := Simulator.new(d, LEVEL, 12345)
	sim.queue_action({"kind": "remove", "node": "app_b"})
	sim.queue_action({"kind": "config_deploy", "node": "app_a",
		"strategy": "big_bang",
		"add_edges": [["app_a", "cache"], ["cache", "db"]],
		"remove_edges": [["app_a", "db"]]})
	sim.step()  # tick 0: actions still pending
	sim.step()  # tick 1: remove applies, big bang lands
	assert_eq(JSON.stringify(d.to_dict()), before,
		"caller's design is unchanged by the run")
	assert_false(sim.live_design().nodes.has("app_b"),
		"the run's live design has the removal")


func test_same_design_object_replays_identically() -> void:
	# AC2: two runs on the same design object, level, seed and log give
	# identical snapshots, including the first tick after the remove.
	var d := _client_app()
	var dumps: Array[String] = []
	var sim := Simulator.new(d, LEVEL, 12345)
	for i in range(5):
		if i == 1:
			sim.queue_action({"kind": "remove", "node": "app"})
		dumps.append(JSON.stringify(sim.step().to_dict()))
	var sim2 := Simulator.new(d, LEVEL, 12345)
	for i in range(5):
		if i == 1:
			sim2.queue_action({"kind": "remove", "node": "app"})
		assert_eq(JSON.stringify(sim2.step().to_dict()), dumps[i],
			"tick %d" % i)
