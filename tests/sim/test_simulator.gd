extends GutTest

## Minimal tick loop: Client -> (LB) -> App(s) -> DB with the §9 placeholder
## numbers (App S 300 req/s, DB M 1200 units/s). read_share 0.9 makes the
## App->DB edge carry rate * (0.9 + 3 * 0.1) = rate * 1.2 DB units.

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9}


func _one_app() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func _two_apps() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app0", "app", {"size": "S"})
	d.add_node("app1", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "lb")
	d.add_edge("lb", "app0")
	d.add_edge("lb", "app1")
	d.add_edge("app0", "db")
	d.add_edge("app1", "db")
	return d


func test_one_app_saturates_at_400() -> void:
	var sim := Simulator.new(_one_app(), LEVEL, 12345)
	# 400 req/s in, capacity 300 → backlog grows 100/tick.
	# Tick 0: backlog 100, wait 100/300. Tick 1: 200, 2/3. Tick 2: 300, 1.0.
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.nodes["app"]["backlog"]), 100.0, 0.0001)
	s = sim.step()
	s = sim.step()
	assert_gt(float(s.nodes["app"]["rho"]), 1.0)  # saturated
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["backlog"]), 300.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["wait"]), 1.0, 0.0001)
	# The App passes only its 300 req/s throughput on, as 300 * 1.2 DB units.
	assert_almost_eq(float(s.edges["client>app"]), 400.0, 0.0001)
	assert_almost_eq(float(s.edges["app>db"]), 360.0, 0.0001)
	# DB M takes 360 of 1200 units: stable.
	assert_almost_eq(float(s.nodes["db"]["backlog"]), 0.0, 0.0001)


func test_two_apps_are_stable_at_400() -> void:
	var sim := Simulator.new(_two_apps(), LEVEL, 12345)
	var s: Snapshot = sim.step()
	for i in range(9):  # 10 ticks total
		s = sim.step()
	# LB splits 400 evenly: 200 per App (rho 2/3), 240 units each to the DB.
	for id in ["app0", "app1"]:
		assert_almost_eq(float(s.nodes[id]["backlog"]), 0.0, 0.0001)
		assert_almost_eq(float(s.nodes[id]["rho"]), 2.0 / 3.0, 0.0001)
	assert_almost_eq(float(s.nodes["db"]["backlog"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["db"]["rho"]), 480.0 / 1200.0, 0.0001)
	assert_almost_eq(float(s.edges["lb>app0"]), 200.0, 0.0001)
	assert_almost_eq(float(s.edges["app1>db"]), 240.0, 0.0001)
	assert_almost_eq(s.error_rate, 0.0, 0.0001)


func test_snapshot_has_all_metrics() -> void:
	var sim := Simulator.new(_two_apps(), LEVEL, 12345)
	var s := sim.step()
	assert_eq(s.tick, 0)
	# One entry per node, with the NodeModel metrics plus healthy.
	for id in ["client", "lb", "app0", "app1", "db"]:
		assert_true(s.nodes.has(id), "missing node %s" % id)
		assert_true(bool(s.nodes[id]["healthy"]))
		for key in ["rate", "rho", "backlog", "wait", "latency", "dropped",
				"throughput"]:
			assert_true(s.nodes[id].has(key), "missing %s on %s" % [key, id])
	# Latency is reported as base + wait (App base 20 ms, wait 20/3 s).
	assert_almost_eq(float(s.nodes["app0"]["wait"]), 0.02 / 3.0, 0.0001)
	assert_almost_eq(float(s.nodes["app0"]["latency"]), 0.02 + 0.02 / 3.0, 0.0001)
	# Every edge carries its req/s rate.
	for key in ["client>lb", "lb>app0", "lb>app1", "app0>db", "app1>db"]:
		assert_true(s.edges.has(key), "missing edge %s" % key)
	# p50/p95/p99 are nearest-rank percentiles of the tick's 200 tracer
	# totals (docs/03 §6). Constant path = lb 0.001 + app 0.02 + db 0.01
	# + 3 edges × 0.001 = 0.044 s, plus an exponential wait (mean 0.0067 s)
	# on the app, so p99 sits above 0.044 and well under 0.25.
	assert_true(s.p50 <= s.p95 and s.p95 <= s.p99, "percentiles not ordered")
	assert_between(s.p99, 0.04, 0.25)
	assert_almost_eq(s.error_rate, 0.0, 0.0001)
	assert_eq(s.cash, 0.0)
	var d := s.to_dict()
	assert_eq(int(d["tick"]), 0)
	assert_eq(d["nodes"], s.nodes)
	assert_eq(d["edges"], s.edges)
	assert_eq(d["p50"], s.p50)
	assert_eq(d["p95"], s.p95)
	assert_eq(d["p99"], s.p99)
	assert_eq(d["error_rate"], s.error_rate)
	assert_eq(d["cash"], s.cash)


func test_cash_after_one_tick() -> void:
	# Stable 100 req/s, all on the tagged ad_view endpoint: ads at $0.01
	# per view earn 100 * $0.01 = $1.00, burn
	# (LB 20 + App S 50 + DB M 300) / 600 = $0.616667.
	# Cash after tick 0: 1000 + 1.00 - 0.616667 = 1000.383333.
	var level := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
		"starting_cash": 1000.0, "ticks_per_month": 600.0,
		"business_model": "ads", "client": {"revenue_per_view": 0.01},
		"endpoints": [{"name": "GET /feed", "share": 1.0, "action": "ad_view",
			"work": [{"op": "read", "entity": "posts", "count": 1}]}]}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "lb")
	d.add_edge("lb", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(s.error_rate, 0.0, 0.0001)
	assert_almost_eq(s.cash, 1000.0 + 1.0 - 370.0 / 600.0, 0.0001)


func test_revenue_only_from_tagged_endpoints() -> void:
	# AC1: ads earn from the ad_view endpoint only. 100 req/s split by
	# share 0.8/0.2 with no errors → 80 ad views * $0.01 = $0.80; the
	# untagged static endpoint earns nothing. Burn (LB 20 + App S 50 +
	# DB M 300) / 600 = $0.616667.
	var level := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
		"starting_cash": 1000.0, "ticks_per_month": 600.0,
		"business_model": "ads", "client": {"revenue_per_view": 0.01},
		"endpoints": [
			{"name": "GET /feed", "share": 0.8, "action": "ad_view",
				"work": [{"op": "read", "entity": "posts", "count": 1}]},
			{"name": "GET /static", "share": 0.2,
				"work": [{"op": "read", "entity": "posts", "count": 1}]},
		]}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "lb")
	d.add_edge("lb", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(s.error_rate, 0.0, 0.0001)
	assert_almost_eq(s.cash, 1000.0 + 0.8 - 370.0 / 600.0, 0.0001)


func test_new_app_serves_after_65_ticks() -> void:
	# Queue add_app before tick 0: the extra server boots for 60 ticks, then
	# the LB health check takes 5 more (docs/02-core-loop.md:116), so it
	# joins at the start of tick 65 and ticks 0..64 run on 1 server.
	var sim := Simulator.new(_one_app(), LEVEL, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s: Snapshot = sim.step()  # tick 0
	assert_eq(s.nodes["app"]["booting"], [65])
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001)
	for i in range(58):  # ticks 1..58
		s = sim.step()
	assert_eq(s.nodes["app"]["booting"], [7])
	s = sim.step()  # tick 59
	assert_eq(s.nodes["app"]["booting"], [6])
	assert_eq(int(s.nodes["app"]["servers"]), 1, "live count, not queued")
	for i in range(60, 64):  # ticks 60..63: health check, still 1 server
		s = sim.step()
	s = sim.step()  # tick 64: last tick on one server, backlog +100 * 65
	assert_eq(s.nodes["app"]["booting"], [1])
	assert_almost_eq(float(s.nodes["app"]["backlog"]), 6500.0, 0.0001)
	s = sim.step()  # tick 65: 2 servers, capacity 600
	assert_eq(s.nodes["app"]["booting"], [])
	assert_eq(int(s.nodes["app"]["servers"]), 2, "count joins with the pool")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["backlog"]), 6300.0, 0.0001)  # 6500 - 200


func test_booting_app_costs_money() -> void:
	# The queued server's $50/month starts right away, not at tick 60:
	# burn (App S 50 * 2) / 600 from tick 0.
	var level := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
		"starting_cash": 1000.0, "revenue_per_request": 0.0,
		"ticks_per_month": 600.0}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_edge("client", "app")
	var sim := Simulator.new(d, level, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s: Snapshot = sim.step()
	assert_almost_eq(s.cash, 1000.0 - 100.0 / 600.0, 0.0001)


func test_replayed_action_log_is_identical() -> void:
	var level := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
		"starting_cash": 100.0, "revenue_per_request": 0.001,
		"ticks_per_month": 600.0}
	var d := _one_app()
	var sim := Simulator.new(d, level, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var dumps: Array[String] = []
	for i in range(70):
		if i == 5:
			sim.queue_action({"kind": "add_app", "node": "app"})
		dumps.append(JSON.stringify(sim.step().to_dict()))
	var log: Array = sim.action_log.duplicate(true)
	assert_eq(log.size(), 2)
	assert_eq(int(log[0][0]), 0)
	assert_eq(int(log[1][0]), 5)
	# Re-simulate design + level + seed + log: byte-identical snapshots.
	var sim2 := Simulator.new(d, level, 12345)
	var j := 0
	for t in range(70):
		while j < log.size() and int(log[j][0]) == t:
			sim2.queue_action(log[j][1])
			j += 1
		assert_eq(JSON.stringify(sim2.step().to_dict()), dumps[t], "tick %d" % t)
	assert_eq(sim2.action_log, log)


func test_simulator_has_no_type_checks() -> void:
	# 014: the loop drives ComponentSims, so simulator.gd keeps no type
	# strings and no fallback tables of its own (docs/03 contract).
	var src: String = FileAccess.get_file_as_string("res://sim/simulator.gd")
	for forbidden in ['"client"', '"lb"', '"app"', '"db"', "SINKS",
			"_mu(", "_cost(", "_base("]:
		assert_false(src.contains(forbidden),
			"simulator.gd still mentions %s" % forbidden)


func test_order_cache_in_sync_after_step() -> void:
	var d := _one_app()
	var sim := Simulator.new(d, LEVEL, 12345)
	sim.step()
	assert_eq(sim._order_version, sim._design.version,
		"order cache tracks the design version")


func test_mid_run_graph_change_recomputes_order() -> void:
	var d := _one_app()
	var sim := Simulator.new(d, LEVEL, 12345)
	sim.step()
	var live: Design = sim.live_design()
	live.add_node("extra", "lb")
	live.add_edge("client", "extra")
	live.add_edge("extra", "db")
	var s: Snapshot = sim.step()
	assert_true(s.nodes.has("extra"), "node added mid-run is simulated")
	assert_eq(sim._order_version, live.version,
		"cache refreshed to new version")


func test_errors_earn_nothing() -> void:
	# App has no downstream: all 100 req/s are unroutable errors, so the
	# ads model sees no successful ad views and cash only drops by the
	# App S burn 50 / 600.
	var level := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
		"starting_cash": 100.0, "ticks_per_month": 600.0,
		"business_model": "ads", "client": {"revenue_per_view": 0.01},
		"endpoints": [{"name": "GET /feed", "share": 1.0, "action": "ad_view",
			"work": [{"op": "read", "entity": "posts", "count": 1}]}]}
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_edge("client", "app")
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(s.error_rate, 1.0, 0.0001)
	assert_almost_eq(s.cash, 100.0 - 50.0 / 600.0, 0.0001)


func test_unroutable_classes_recorded_on_nodes() -> void:
	# AC3: app -> replica only, so "read" is the single class with an
	# accepting target; api/write/job have nowhere to go. The client's api
	# reaches the App, and the sink records nothing.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("rep0", "replica", {"size": "S"})
	d.add_edge("client", "app")
	d.add_edge("app", "rep0")
	var sim := Simulator.new(d, LEVEL, 12345)
	var s: Snapshot = sim.step()
	assert_eq(s.nodes["app"]["unroutable"], ["api", "write", "job"])
	assert_eq(s.nodes["client"]["unroutable"], [])
	assert_false(s.nodes["rep0"].has("unroutable"))


func test_lb_without_downstream_is_all_unroutable() -> void:
	# LB has no downstream at all: every class is unroutable, in order.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("lb", "lb")
	d.add_edge("client", "lb")
	var sim := Simulator.new(d, LEVEL, 12345)
	var s: Snapshot = sim.step()
	assert_eq(s.nodes["lb"]["unroutable"],
		["api", "read", "write", "job", "static"])
