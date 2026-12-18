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
