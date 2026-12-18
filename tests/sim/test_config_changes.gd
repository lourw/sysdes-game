extends GutTest

## Atomic config-change apply (AC1's mutation half): Simulator
## .apply_config_changes lands edge rewiring + node config (cache pattern)
## on the live design in one step — either everything lands or nothing does.
## Rollout timing is T3; this tests the apply itself.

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


func test_apply_rewire_lands() -> void:
	# Full change set (app>db → app>cache>db + read-through) returns "" and
	# the next step()'s snapshot shows the new graph, the new pattern, and
	# traffic still ending in db via cache forwarding.
	var sim := Simulator.new(_graph_with_cache(), LEVEL, 12345)
	sim.step()  # tick 0: pre-change baseline
	var why: String = sim.apply_config_changes(
		[["app", "cache"], ["cache", "db"]], [["app", "db"]],
		{"cache": {"pattern": "read-through"}})
	assert_eq(why, "")
	var snap: Snapshot = sim.step()  # tick 1: new topo order is live
	assert_true(bool(snap.edges.has("app>cache")))
	assert_true(bool(snap.edges.has("cache>db")))
	assert_false(bool(snap.edges.has("app>db")))  # idle edges never appear
	var csim: CacheSim = sim.component("cache") as CacheSim
	assert_eq(csim.pattern, "read-through")
	# Hand-computed: 400 req/s in, read_share 0.9 → cache forwards its miss
	# share (0.1 × 400 = 40 req/s) on to db, so cache>db carries load.
	assert_gt(float(snap.edges["cache>db"]), 0.0)


func test_apply_is_atomic() -> void:
	# removes [app>cache] is valid alone, but adds [db>app] then closes
	# app→db→app on the copy: _config_change_reason refuses and the live
	# design keeps the edge it would have removed — no partial apply.
	# (Packet's [["db","client"]]/[["app","db"]] set is NOT refused under
	# T1's removals-before-additions: removing app>db first breaks the
	# path, so no cycle; see report follow-ups.)
	var sim := Simulator.new(_graph_with_cache(), LEVEL, 12345)
	sim.step()
	var why: String = sim.apply_config_changes(
		[["db", "app"]], [["app", "cache"]],
		{"cache": {"pattern": "read-through"}})
	assert_eq(why, "Cycle")
	var snap: Snapshot = sim.step()
	assert_true(bool(snap.edges.has("app>db")))
	assert_false(bool(snap.edges.has("db>client")))
	assert_false(bool(snap.edges.has("db>app")))
	var csim: CacheSim = sim.component("cache") as CacheSim
	assert_eq(csim.pattern, "cache-aside")  # config untouched too
