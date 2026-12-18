extends GutTest

## Config deploy (docs/03 §7b): a queued, validated edge + cache-pattern
## change set rides a rollout strategy — rolling dips pool capacity one batch
## at a time and the changes land only when the last batch returns (AC1: not
## at once, not mid-roll); big bang lands at once.

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _graph_with_cache() -> Design:
	# client → app(S, 2) → db, plus an unwired cache S (client free).
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_node("db", "db", {"size": "S"})
	d.add_node("cache", "cache", {"size": "S"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func _change_set() -> Dictionary:
	# Rewire app>db through the cache and switch it to read-through.
	return {"add_edges": [["app", "cache"], ["cache", "db"]],
		"remove_edges": [["app", "db"]],
		"set_config": {"cache": {"pattern": "read-through"}}}


func test_rolling_config_deploy_lands_at_end() -> void:
	# Batch 1 on a 2-server pool: 2 batches × 65 ticks, dip of exactly one
	# server the whole roll; the change set lands at tick 131, not before.
	var sim := Simulator.new(_graph_with_cache(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: no action yet
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	var cs: Dictionary = _change_set()
	sim.queue_action({"kind": "config_deploy", "node": "app",
		"strategy": "rolling", "batch": 1,
		"add_edges": cs["add_edges"], "remove_edges": cs["remove_edges"],
		"set_config": cs["set_config"]})
	s = sim.step()  # tick 1: op live, first batch drained
	assert_eq(sim.operations.size(), 1)
	var op: Operation = sim.operations[0]
	assert_eq(op.kind, "config_deploy")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001)
	assert_true(bool(s.edges.has("app>db")))  # old graph still live
	assert_false(bool(s.edges.has("app>cache")))
	for i in range(2, 66):  # mid-roll: dip continues, graph unchanged
		s = sim.step()
		assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001,
			"tick %d" % i)
	s = sim.step()  # tick 66: batch swap, still mid-roll
	assert_false(bool(s.edges.has("app>cache")))  # changes do NOT land early
	assert_true(bool(s.edges.has("app>db")))
	for i in range(67, 131):  # ticks 67..130: still one batch out
		s = sim.step()
	s = sim.step()  # tick 131: last batch back, the changes land (AC1)
	assert_true(sim.operations.is_empty())
	assert_eq(op.phase, "in_rotation")
	assert_true(bool(s.edges.has("app>cache")))
	assert_true(bool(s.edges.has("cache>db")))
	assert_false(bool(s.edges.has("app>db")))
	var csim: CacheSim = sim.component("cache") as CacheSim
	assert_eq(csim.pattern, "read-through")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)


func test_big_bang_config_deploy_instant() -> void:
	# No rollout: the first step after the queue already shows the new graph;
	# the op is done inside start(), so it drops the same tick.
	var sim := Simulator.new(_graph_with_cache(), LEVEL, 12345)
	sim.step()  # tick 0
	var cs: Dictionary = _change_set()
	sim.queue_action({"kind": "config_deploy", "node": "app",
		"strategy": "big_bang",
		"add_edges": cs["add_edges"], "remove_edges": cs["remove_edges"],
		"set_config": cs["set_config"]})
	var s: Snapshot = sim.step()  # tick 1: changes already landed
	assert_true(bool(s.edges.has("app>cache")))
	assert_true(bool(s.edges.has("cache>db")))
	assert_false(bool(s.edges.has("app>db")))
	assert_true(sim.operations.is_empty())
