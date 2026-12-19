extends GutTest

## Backpressure (docs/03 §3): effective capacity is capped by Little's Law
## on the *previous* tick's response time, so in-flight requests never
## exceed max_concurrency: a slow DB starves the App in front of it while
## the App's CPU stays idle. Hand-computed from the mu tables (App L 1500,
## DB S 500) and the App->DB amplification 0.9 + 3 * 0.1 = 1.2: 500 req/s
## offers the 500-unit DB 600 units/s, so its wait grows 0.2 s per tick.

const MC := 5
const LEVEL := {"curve": [[0, 500.0], [60, 500.0]], "read_share": 0.9}


func _chain(app_mc: int) -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "L", "max_concurrency": app_mc})
	d.add_node("db", "db", {"size": "S"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_slow_db_caps_app_throughput() -> void:
	var sim := Simulator.new(_chain(MC), LEVEL, 12345)
	var first: Snapshot = sim.step()
	# Tick 0 has no previous response time: uncapped (the documented lag).
	assert_almost_eq(float(first.nodes["app"]["throughput"]), 500.0, 0.001)
	assert_eq(float(first.nodes["app"]["effective_capacity"]), INF)
	# The DB gets 500 * 1.2 = 600 units/s vs capacity 500: overloaded,
	# backlog 100 and wait 100/500 = 0.2 s already on tick 0.
	assert_almost_eq(float(first.nodes["db"]["backlog"]), 100.0, 0.0001)
	assert_almost_eq(float(first.nodes["db"]["wait"]), 0.2, 0.0001)
	var prev: Snapshot = first
	var s: Snapshot = first
	for i in range(9):  # ticks 1..9
		prev = s
		s = sim.step()
	var app: Dictionary = s.nodes["app"]
	var prev_rt: float = float(prev.nodes["app"]["response_time"])
	# Little's Law cap: throughput <= mc * servers / prev response time.
	assert_lt(float(app["throughput"]), float(MC) / prev_rt + 0.001)
	# The lesson: the App's CPU (rate / raw capacity = 500/1500) stays low.
	assert_lt(float(app["rho"]), 0.5)
	# And its response time is raised: DB overload plus its own backlog.
	assert_gt(float(app["response_time"]), 1.0)


func test_unlimited_app_passes_all_traffic() -> void:
	# Control: same design, max_concurrency 0 = unlimited: the coupling,
	# not the queueing math, is what capped the throughput above.
	var sim := Simulator.new(_chain(0), LEVEL, 12345)
	var s: Snapshot = sim.step()
	for i in range(9):
		s = sim.step()
	assert_almost_eq(float(s.nodes["app"]["throughput"]), 500.0, 0.01)
	assert_eq(float(s.nodes["app"]["effective_capacity"]), INF)


func _mc_queue_chain(with_queue: bool) -> Design:
	# App M x3 (3 * 700 = 2100/s, mc 5) fed 600 req/s, DB S (500/s).
	# The packet's "db M count 10" has 12000/s of capacity and cannot be
	# slow at 100 req/s, so the DB is sized to actually starve: it drains
	# less than it receives while the App's own cap stays open.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "M", "count": 3, "max_concurrency": MC})
	d.add_node("db", "db", {"size": "S"})
	d.add_edge("client", "app")
	if with_queue:
		d.add_node("queue", "queue")
		d.add_edge("app", "queue")
		d.add_edge("queue", "db")
	else:
		d.add_edge("app", "db")
	return d


func test_queue_stops_the_coupling() -> void:
	# AC2 (docs/03 §3, Queue row): a Queue between App and DB breaks the
	# coupling — the ack is the App's response, so the slow DB neither
	# slows nor caps the App; the wait shows up as lag on the queue and
	# backlog on the DB. Hand-computed with 600 req/s: the queue chain's
	# level is one enqueue endpoint (share 1.0), so the class-routed App
	# sends the queue exactly 600 msg/s (no App amplification; item 104
	# — reads never entered a queue, the even split did), the DB is
	# 100/s short, so its backlog grows 100/tick and its wait reaches
	# 1000/500 = 2.0 s on tick 9. (A queue never grows backlog from a
	# slow downstream in this scalar model — the lag lands on its
	# response_time, asserted below.)
	var level := {
		"curve": [[0, 600.0], [60, 600.0]],
		"read_share": 0.9,
		"endpoints": [
			{"name": "POST /job", "share": 1.0,
				"work": [{"op": "enqueue", "job": "process"}]},
		],
	}
	var sim := Simulator.new(_mc_queue_chain(true), level, 12345)
	var s: Snapshot = sim.step()
	for i in range(9):  # ticks 1..9
		s = sim.step()
	var app: Dictionary = s.nodes["app"]
	var queue: Dictionary = s.nodes["queue"]
	# The coupling is gone: the App absorbs only the queue's ack latency.
	assert_almost_eq(float(app["response_time"]),
		float(app["latency"]) + float(queue["latency"]), 0.001)
	assert_lt(float(app["response_time"]), 0.1)
	# No concurrency cap: in-flight = lambda * rt = 600 * 0.0221 = 13.2 <
	# mc * servers = 15, so the cap (15 / 0.0221 = 679.7) stays open.
	assert_gte(float(app["throughput"]), 99.0)
	# The DB pain surfaced as lag, not app slowness: the queue's own
	# response time keeps the full downstream wait (0.002 + 2.01 s), and
	# the DB backlog (100/tick) is where the queueing sits.
	assert_gt(float(queue["response_time"]), 1.0)
	assert_gt(float(s.nodes["db"]["backlog"]), 0.0)
	# Control: same App/DB/load without the queue — the DB gets the App's
	# 1.2x units (720/s from the no-endpoint read_share amp), the App's
	# response time blows up and Little's Law (15 / rt) throttles the
	# App to a trickle: the queue's doing.
	var control_level := {"curve": [[0, 600.0], [60, 600.0]], "read_share": 0.9}
	var sim2 := Simulator.new(_mc_queue_chain(false), control_level, 12345)
	var c: Snapshot = sim2.step()
	for i in range(9):  # ticks 1..9
		c = sim2.step()
	var capp: Dictionary = c.nodes["app"]
	assert_lt(float(capp["throughput"]), 5.0)
	assert_gt(float(capp["response_time"]), 1.0)


func _simple_chain() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_timeout_default_no_errors() -> void:
	# AC3 (docs/03:210): default timeout is 2 s. Hand-computed at 150 req/s,
	# read_share 0.9: App S ρ = 150/300 = 0.5, wait = (1/300) * 0.5 / 0.5
	# = 0.00333 → latency 0.0233. The DB gets 150 * 1.2 = 180 units/s,
	# ρ = 180/1200 = 0.15, wait = (1/1200) * 0.15 / 0.85 = 0.00015 →
	# latency 0.0101. Client response time = 0.0233 + 0.0101 = 0.0335 s,
	# far below 2 s: no timeout errors anywhere.
	var level := {"curve": [[0, 150.0], [60, 150.0]], "read_share": 0.9}
	var sim := Simulator.new(_simple_chain(), level, 12345)
	var s: Snapshot = sim.step()
	var client: Dictionary = s.nodes["client"]
	assert_almost_eq(float(client["response_time"]), 0.033, 0.005)
	assert_eq(float(client["timeout_errors"]), 0.0)
	assert_almost_eq(float(client["error_rate"]), 0.0, 0.0001)


func test_timeout_below_latency_counts_errors() -> void:
	# Same chain, timeout 0.01 s < 0.0335 s: every request times out at the
	# client (strict >; none sits exactly at the boundary). Timeouts stay on
	# the client — nothing downstream failed.
	var level := {
		"curve": [[0, 150.0], [60, 150.0]],
		"read_share": 0.9,
		"timeout": 0.01,
	}
	var sim := Simulator.new(_simple_chain(), level, 12345)
	var s: Snapshot = sim.step()
	var client: Dictionary = s.nodes["client"]
	assert_almost_eq(float(client["timeout_errors"]), 150.0, 0.01)
	assert_almost_eq(float(client["error_rate"]), 1.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)


func test_timeouts_still_consume_capacity() -> void:
	# AC3: timed-out requests still consumed capacity (docs/03:210). The
	# packet's "app(S) -> db(M, count 10) at 100 req/s" cannot be slow
	# (12000 units/s of DB for 120 units/s offered), so — like the note on
	# _mc_queue_chain — the DB is sized to actually starve: the T1 chain at
	# 500 req/s offers the S DB 600/s, its backlog grows 100/tick, and the
	# client's response time passes 2.0 s after ~10 ticks. max_concurrency
	# 0 so no cap interferes.
	var on := {
		"curve": [[0, 500.0], [60, 500.0]],
		"read_share": 0.9,
		"timeout": 0.01,
	}
	var off := {
		"curve": [[0, 500.0], [60, 500.0]],
		"read_share": 0.9,
		"timeout": 1000.0,  # never trips
	}
	var sim := Simulator.new(_chain(0), on, 12345)
	var s: Snapshot = sim.step()
	for i in range(11):  # ticks 1..11: DB backlog 1200, wait 2.4 s
		s = sim.step()
	var client: Dictionary = s.nodes["client"]
	assert_gt(float(client["response_time"]), 2.0)
	assert_almost_eq(float(client["timeout_errors"]), 500.0, 0.01)
	# Control run: identical design/load, timeout 1000 s never trips.
	var sim2 := Simulator.new(_chain(0), off, 12345)
	var c: Snapshot = sim2.step()
	for i in range(11):  # ticks 1..11
		c = sim2.step()
	assert_eq(float(c.nodes["client"]["timeout_errors"]), 0.0)
	# The load consumed is identical: the timeout relieved nothing.
	assert_almost_eq(float(s.nodes["db"]["throughput"]),
		float(c.nodes["db"]["throughput"]), 0.001)
	assert_almost_eq(float(s.nodes["db"]["backlog"]),
		float(c.nodes["db"]["backlog"]), 0.001)
	assert_almost_eq(float(s.nodes["app"]["throughput"]),
		float(c.nodes["app"]["throughput"]), 0.001)
	# Not vacuous: the shared backlog really is growing.
	assert_gt(float(s.nodes["db"]["backlog"]), 0.0)


func test_timeouts_count_in_the_run_error_rate() -> void:
	# Item 102 bug 1: timeout_errors never reached snap.error_rate. Chain
	# client -> App S -> DB S at 400 req/s, read_share 0.9 (amplification
	# 0.9 + 3 * 0.1 = 1.2): the App S (300/s) is overloaded — backlog
	# grows 100/tick, wait = backlog/300 passes the 2 s default timeout
	# after ~6 ticks — while the DB gets 400 * 1.2 = 480/s vs its 500/s
	# (ρ 0.96, stable). Nothing drops or errors anywhere: every failure is
	# a client timeout. After 60 steps all 400 req/s time out, so the
	# run's error rate is 400/400 = 1.0 (it was 0.0 before the fix).
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "S"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	var level := {"curve": [[0, 400.0], [120, 400.0]], "read_share": 0.9}
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	for i in range(59):  # ticks 1..59
		s = sim.step()
	assert_almost_eq(float(s.nodes["client"]["timeout_errors"]), 400.0, 0.01)
	# Not vacuous: no node drops or errors — the rate can only come from
	# timeouts, which is exactly what the old formula ignored.
	assert_almost_eq(float(s.nodes["app"]["dropped"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["db"]["dropped"]), 0.0, 0.0001)
	assert_almost_eq(s.error_rate, 1.0, 0.0001)


func test_error_rate_never_exceeds_one() -> void:
	# Item 102 bug 2: the run's error rate could exceed 1. _chain(0)
	# (App L, DB S) at 400 req/s, read_share 0.0: every request is a write,
	# so the DB takes 400 * 3 = 1200 units/s; crashed from tick 0 it drops
	# all 1200 — errors/emitted = 1200/400 = 3.0. A rate is a fraction of
	# requests: capped at 1.0. The App's propagated rate is 1200 * 1.0 /
	# 400 = 3.0 too (its edges carry amplified DB units), also capped.
	var level := {
		"curve": [[0, 400.0], [120, 400.0]],
		"read_share": 0.0,
		"events": [{"kind": "crash", "node": "db", "at": 0, "duration": 60}],
	}
	var sim := Simulator.new(_chain(0), level, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.nodes["db"]["dropped"]), 1200.0, 0.001)
	assert_almost_eq(s.error_rate, 1.0, 0.0001)  # was 3.0 before the fix
	for nid: String in s.nodes:
		var rate: float = float(s.nodes[nid]["error_rate"])
		assert_between(rate, 0.0, 1.0, "error_rate of %s" % nid)


func test_max_concurrency_defaults() -> void:
	# max_concurrency comes from the node prop; unset = unlimited (docs/03 §3).
	# The packet's "Apps default to 50/instance" is NOT shipped: it rewrites
	# the pinned saturation numbers in test_simulator.gd (400 req/s on App S
	# is ~146 in flight); it needs an owner decision, see the T1 report.
	assert_eq(AppSim.new({}, {}).max_concurrency(), 0)
	assert_eq(AppSim.new({"max_concurrency": 7}, {}).max_concurrency(), 7)
	assert_eq(AppSim.new({"max_concurrency": 0}, {}).max_concurrency(), 0)
	assert_eq(DbSim.new({}, {}).max_concurrency(), 0)
