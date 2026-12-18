extends GutTest

## config_deploy queue-time validation (docs/03 §7b, AC2): queue_action
## returns "" when it accepts an action and the refusal reason when the
## change would make an invalid graph; refused actions never reach
## action_log (replay determinism). Accepted actions stay log-only until
## the ConfigDeploy operation lands (T3).

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _wired_with_cache() -> Design:
	# client → app(S,2) → db, plus an unwired cache S: the rewire under
	# test replaces app>db with app>cache and cache>db.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_node("cache", "cache", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func _four_server_app() -> Design:
	# client → app(S, 4): a rolling deploy dips one batch at a time.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 4})
	d.add_edge("client", "app")
	return d


func test_valid_rewire_accepted() -> void:
	var sim := Simulator.new(_wired_with_cache(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "config_deploy",
		"node": "app", "strategy": "rolling", "batch": 1,
		"add_edges": [["app", "cache"], ["cache", "db"]],
		"remove_edges": [["app", "db"]],
		"set_config": {"cache": {"pattern": "read-through"}}})
	assert_eq(reason, "")
	sim.step()  # tick 0: the action is applied at the start of the step
	assert_eq(sim.action_log.size(), 1)
	assert_eq(sim.operations.size(), 1)  # T3: the deploy goes live
	assert_eq(sim.operations[0].kind, "config_deploy")


func test_cycle_refused() -> void:
	var sim := Simulator.new(_wired_with_cache(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "config_deploy",
		"node": "app", "strategy": "rolling", "batch": 1,
		"add_edges": [["db", "client"]], "remove_edges": []})
	assert_eq(reason, "Cycle")
	var s: Snapshot = sim.step()
	assert_true(sim.action_log.is_empty())  # refused → never logged
	assert_true(s.edges.has("app>db"))  # live design untouched
	assert_false(s.edges.has("db>client"))


func test_unknown_edge_refused() -> void:
	var sim := Simulator.new(_wired_with_cache(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "config_deploy",
		"node": "app", "strategy": "rolling", "batch": 1,
		"add_edges": [], "remove_edges": [["cache", "db"]]})
	assert_eq(reason, "Unknown edge")


func test_bad_strategy_refused() -> void:
	# blue_green/canary cannot split a graph fact across two pools.
	var sim := Simulator.new(_wired_with_cache(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "config_deploy",
		"node": "app", "strategy": "canary", "batch": 1,
		"add_edges": [["app", "cache"]], "remove_edges": []})
	assert_eq(reason, "Strategy not supported for config deploys")


func test_unknown_config_node_refused() -> void:
	var sim := Simulator.new(_wired_with_cache(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "config_deploy",
		"node": "app", "strategy": "big_bang",
		"add_edges": [], "remove_edges": [],
		"set_config": {"nope": {"pattern": "read-through"}}})
	assert_eq(reason, "Unknown node")


func test_other_kinds_return_empty() -> void:
	var sim := Simulator.new(_wired_with_cache(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "add_app", "node": "app"})
	assert_eq(reason, "")


# --- one rollout at a time per node (docs/02 "Deploy strategies") ------

const REL := {"name": "v2.1", "cpu_reduction": 0.3}
const BUSY := "A rollout is already running on this node"


func test_second_rollout_is_refused() -> void:
	# Regression: two rolling deploys queued in one tick on the same node
	# used to both run and double-dip the server pool.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "rolling", "batch": 1, "release": REL})
	assert_eq(reason, "")
	reason = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "rolling", "batch": 2, "release": REL})
	assert_eq(reason, BUSY)  # refused while the first is queued
	sim.step()  # tick 0: the refused action never reached action_log
	assert_eq(sim.action_log.size(), 1)
	assert_eq(sim.operations.size(), 1)
	for i in range(1, 10):  # the live roll never takes the pool negative
		var s: Snapshot = sim.step()
		assert_true(int(s.nodes["app"]["servers"]) >= 0, "tick %d" % i)


func test_big_bang_during_a_canary_is_refused() -> void:
	# A live Operation (not just a pending action) blocks the next rollout.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "canary", "release": REL})
	assert_eq(reason, "")
	sim.step()  # tick 0: canary goes live
	sim.step()  # tick 1: still in the 5% stage
	reason = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "big_bang", "release": REL})
	assert_eq(reason, BUSY)
	assert_eq(sim.operations.size(), 1)


func test_rollout_allowed_after_the_last_one_ends() -> void:
	# Rolling on 4 servers, batch 2: 2 batches × 65 ticks (test_rolling_deploy).
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "rolling", "batch": 2, "release": REL})
	assert_eq(reason, "")
	sim.step()  # tick 0: op live
	var guard := 0
	while not sim.operations.is_empty() and guard < 400:
		sim.step()
		guard += 1
	assert_true(sim.operations.is_empty())  # the roll landed, it did not stall
	reason = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "rolling", "batch": 1, "release": REL})
	assert_eq(reason, "")


# --- every action kind is validated at queue time (AC2) -----------------

func test_unknown_kind_is_refused() -> void:
	# A kind the simulator cannot run is refused at once, never logged.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "shrink", "node": "app"})
	assert_eq(reason, "Unknown action")
	sim.step()
	assert_true(sim.action_log.is_empty())  # refused → never logged


func test_unknown_node_is_refused() -> void:
	# A node outside the live design is refused for every kind.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "add_app", "node": "nope"})
	assert_eq(reason, "Unknown node")
	reason = sim.queue_action({"kind": "remove", "node": "nope"})
	assert_eq(reason, "Unknown node")
	sim.step()
	assert_true(sim.action_log.is_empty())  # refused → never logged


func test_unknown_strategy_is_refused() -> void:
	# Only the four strategies _make_operation knows are accepted.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "yolo", "release": REL})
	assert_eq(reason, "Unknown strategy")
	sim.step()
	assert_true(sim.action_log.is_empty())  # refused → never logged


func test_other_nodes_are_not_blocked() -> void:
	# A rollout on app never blocks a rollout on worker.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_node("worker", "app", {"size": "S", "count": 2})
	d.add_edge("client", "app")
	d.add_edge("client", "worker")
	var sim := Simulator.new(d, LEVEL, 12345)
	var reason: String = sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "rolling", "batch": 1, "release": REL})
	assert_eq(reason, "")
	reason = sim.queue_action({"kind": "deploy", "node": "worker",
		"strategy": "rolling", "batch": 1, "release": REL})
	assert_eq(reason, "")
	sim.step()  # tick 0: both rolls go live side by side
	assert_eq(sim.operations.size(), 2)


func test_rollback_during_a_rolling_deploy_is_refused() -> void:
	# A live rollout that cannot switch back must not be undone mid-roll.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "rolling", "batch": 1, "release": REL})
	sim.step()  # tick 0: rolling deploy live
	var reason: String = sim.queue_action({"kind": "rollback", "node": "app"})
	assert_eq(reason, BUSY)
	sim.step()
	assert_eq(sim.action_log.size(), 1)  # refused → never logged


func test_rollback_during_a_blue_green_is_allowed() -> void:
	# Blue-green handles its own rollback (docs/03:299): the exception.
	var sim := Simulator.new(_four_server_app(), LEVEL, 12345)
	sim.queue_action({"kind": "deploy", "node": "app",
		"strategy": "blue_green", "release": REL})
	sim.step()  # tick 0: blue-green live
	var reason: String = sim.queue_action({"kind": "rollback", "node": "app"})
	assert_eq(reason, "")
