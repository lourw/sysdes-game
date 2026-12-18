extends GutTest

## Tracers.sample over Client -> LB -> {App0, App1} -> DB with 400 req/s in
## (docs/03 §6). Base latencies: client 0.0, lb 0.001, app 0.02, db 0.01;
## waits 0 except 0.1 on both apps; 3 edges × 0.001. Fixed seeds make the
## statistical bounds deterministic.

const WEIGHTS := {
	"client>lb": 400.0, "lb>app0": 200.0, "lb>app1": 200.0,
	"app0>db": 200.0, "app1>db": 200.0,
}

# Every tracer pays 4 node base latencies + 3 edge latencies:
# 0.0 + 0.001 + 0.02 + 0.01 + 3 * 0.001 = 0.034 s (exponential wait ≥ 0).
const MIN_TOTAL := 0.034

# Same level as tests/sim/test_simulator.gd: 400 req/s flat.
const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9}


func _design() -> Design:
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


func _nodes() -> Dictionary:
	return {
		"client": {"rate": 400.0, "wait": 0.0},
		"lb": {"rate": 400.0, "wait": 0.0},
		"app0": {"rate": 200.0, "wait": 0.1},
		"app1": {"rate": 200.0, "wait": 0.1},
		"db": {"rate": 400.0, "wait": 0.0},
	}


func _sample(seed: int, eps: Array = []) -> Dictionary:
	var d := _design()
	var sims: Dictionary = {}
	for id in d.nodes:
		sims[id] = ComponentRegistry.create(str(d.nodes[id]["type"]), d.nodes[id], {})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return Tracers.sample(d, sims, _nodes(), WEIGHTS, eps, rng)


func test_split_proportional_to_flow() -> void:
	var r := _sample(7)
	var totals: Array = r["totals"]
	assert_eq(totals.size(), Tracers.COUNT)
	var visits: Dictionary = r["visits"]
	assert_eq(int(visits["client"]), 200)
	assert_eq(int(visits["db"]), 200)
	var a0: int = int(visits.get("app0", 0))
	var a1: int = int(visits.get("app1", 0))
	assert_eq(a0 + a1, 200)  # every tracer takes exactly one app
	assert_between(a0, 75, 125)  # 50/50 split by flow weight
	assert_between(a1, 75, 125)


func test_times_match_hand_math() -> void:
	var totals: Array = _sample(7)["totals"]
	var sum: float = 0.0
	for t in totals:
		assert_gte(float(t), MIN_TOTAL - 1e-9)  # base latencies + edges
		sum += float(t)
	# mean = 0.034 deterministic + 0.1 mean exponential wait (200 samples).
	assert_between(sum / totals.size(), 0.115, 0.175)


## Absorption (AC2): a CDN with 95% hit rate ends tracers at the edge —
## only the miss share walks on to the origin.
func test_cdn_hits_end_at_the_edge() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	d.add_edge("app", "db")
	var sims: Dictionary = {}
	for id in d.nodes:
		sims[id] = ComponentRegistry.create(str(d.nodes[id]["type"]), d.nodes[id], {})
	# Steady 100 req/s: CDN absorbs 95 (hit_rate 0.95), forwards 5.
	var nodes := {
		"client": {"rate": 100.0, "wait": 0.0, "throughput": 100.0},
		"cdn": {"rate": 100.0, "wait": 0.0, "throughput": 100.0},
		"app": {"rate": 5.0, "wait": 0.0, "throughput": 5.0},
		"db": {"rate": 5.0, "wait": 0.0, "throughput": 5.0},
	}
	var weights := {"client>cdn": 100.0, "cdn>app": 5.0, "app>db": 5.0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var visits: Dictionary = Tracers.sample(d, sims, nodes, weights, [], rng)["visits"]
	assert_eq(int(visits["cdn"]), 200)  # every tracer passes the CDN
	# 200 draws at p=0.05 → mean 10; P(0) ≈ 4e-5, P(>30) ≈ 1e-6.
	assert_between(int(visits.get("app", 0)), 1, 30)


func test_deterministic() -> void:
	var a: Array = _sample(7)["totals"]
	assert_eq(a, _sample(7)["totals"])
	assert_ne(a, _sample(8)["totals"])


func test_endpoint_attribution() -> void:
	var eps: Array = _sample(7, [{"share": 0.7}, {"share": 0.3}])["endpoints"]
	assert_eq(eps.size(), 200)
	var c0: int = 0
	var c1: int = 0
	for e in eps:
		if int(e) == 0:
			c0 += 1
		elif int(e) == 1:
			c1 += 1
	assert_eq(c0 + c1, 200)
	assert_between(c0, 120, 160)  # binomial n=200 p=0.7, mean 140
	assert_between(c1, 40, 80)
	for e in _sample(7)["endpoints"]:
		assert_eq(int(e), -1)  # no endpoints → untagged


## Wiring: Simulator.step() samples tracers once per tick onto the snapshot.

func test_sim_samples_200_tracers() -> void:
	var s := Simulator.new(_design(), LEVEL, 12345).step()
	assert_eq(s.tracer_totals.size(), Tracers.COUNT)
	assert_eq(s.tracer_endpoints.size(), Tracers.COUNT)
	assert_eq(int(s.tracer_visits["client"]), 200)  # sole source takes all
	var a0: int = int(s.tracer_visits.get("app0", 0))
	var a1: int = int(s.tracer_visits.get("app1", 0))
	assert_eq(a0 + a1, 200)  # LB splits 200/200 → every tracer hits one app
	assert_between(a0, 75, 125)
	assert_between(a1, 75, 125)


## Decoupling (AC3): a Queue acks, so tracers end there; the worker pool
## behind it never enters a tracer's response time. 800 req/s over 20 steps:
## every tracer stops at client + edge + queue ack + queue wait ≈ 0.003 s,
## so p99 stays well under 0.1 s (without the stop it would ride the worker
## and DB too). Workers boot at tick 45, but the stop is structural: the
## weight to the worker stays 0 and the Queue never gets dests.
func test_tracers_end_at_a_queue() -> void:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("queue", "queue")
	d.add_node("worker", "worker")
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "queue")
	d.add_edge("queue", "worker")
	d.add_edge("worker", "db")
	var level := {"curve": [[0, 800.0], [300, 800.0]]}
	var sim := Simulator.new(d, level, 4242)
	var s: Snapshot = null
	for i in range(20):
		s = sim.step()
	assert_almost_eq(float(s.nodes["queue"]["throughput"]), 800.0, 0.0001)
	assert_eq(int(s.tracer_visits.get("worker", 0)), 0)  # no tracer crosses the ack
	assert_lt(s.p99, 0.1)


func test_tracer_stream_deterministic() -> void:
	var a: Array = []
	var sim := Simulator.new(_design(), LEVEL, 4242)
	for i in range(3):
		a.append((sim.step() as Snapshot).tracer_totals)
	var b: Array = []
	sim = Simulator.new(_design(), LEVEL, 4242)
	for i in range(3):
		b.append((sim.step() as Snapshot).tracer_totals)
	for i in range(3):
		assert_eq(a[i], b[i])  # same seed → same draws every tick
	assert_ne(
		Simulator.new(_design(), LEVEL, 99).step().tracer_totals,
		Simulator.new(_design(), LEVEL, 100).step().tracer_totals
	)


func test_tracers_do_not_move_other_numbers() -> void:
	# Same numbers as test_snapshot_has_all_metrics (test_simulator.gd): the
	# tracer draws live on their own RNG stream and must not perturb Traffic.
	var s := Simulator.new(_design(), LEVEL, 12345).step()
	assert_almost_eq(float(s.nodes["app0"]["wait"]), 0.02 / 3.0, 0.0001)
	assert_almost_eq(float(s.nodes["app0"]["latency"]), 0.02 + 0.02 / 3.0, 0.0001)
	assert_almost_eq(float(s.nodes["app1"]["wait"]), 0.02 / 3.0, 0.0001)
	assert_almost_eq(float(s.nodes["app0"]["backlog"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["db"]["backlog"]), 0.0, 0.0001)
	for key in ["client>lb", "lb>app0", "lb>app1", "app0>db", "app1>db"]:
		assert_true(s.edges.has(key), "missing edge %s" % key)
	assert_almost_eq(float(s.edges["lb>app0"]), 200.0, 0.0001)
	assert_almost_eq(float(s.edges["lb>app1"]), 200.0, 0.0001)


## Percentiles (AC2): nearest-rank over the tick's tracer totals.

func test_percentile_hand_math() -> void:
	var vals: Array = []
	for i in range(1, 201):
		vals.append(float(i))
	var p: Dictionary = Tracers.percentiles(vals)
	assert_eq(float(p["p50"]), 100.0)  # ceil(0.50 * 200) = 100th value
	assert_eq(float(p["p95"]), 190.0)  # ceil(0.95 * 200) = 190th value
	assert_eq(float(p["p99"]), 198.0)  # ceil(0.99 * 200) = 198th value
	var empty: Dictionary = Tracers.percentiles([])
	assert_eq(float(empty["p50"]), 0.0)
	assert_eq(float(empty["p95"]), 0.0)
	assert_eq(float(empty["p99"]), 0.0)


func test_p99_matches_mm1_theory() -> void:
	# client -> db, DB M = one M/M/1 at 1200 units/s. 400 req/s flat, so
	# rho = 1/3 and Sakasegawa wait = (1/1200)·(1/3)^(sqrt(4)-1)/(1 − 1/3)
	# = 1/2400 s, constant every tick. A tracer is client 0 + edge 0.001
	# + db(0.01 + Exp(mean 1/2400)); theory p99 of Exp is mean·ln(100):
	# 0.011 + ln(100)/2400 = 0.0129188 s. Sample noise over 200×300 draws
	# is ~1%, so a 10% band is comfortable.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "db")
	var theory: float = 0.011 + log(100.0) / 2400.0
	var sim := Simulator.new(d, {"curve": [[0, 400.0], [300, 400.0]]}, 4242)
	var acc: float = 0.0
	for i in range(300):
		acc += (sim.step() as Snapshot).p99
	var mean_p99: float = acc / 300.0
	assert_between(mean_p99, theory * 0.9, theory * 1.1)


## Per-endpoint percentiles (AC2): the tick's tracer totals grouped by the
## endpoint index each tracer drew at sample time.

func test_endpoint_percentiles() -> void:
	var level: Dictionary = LEVEL.duplicate(true)
	level["endpoints"] = [
		{"name": "feed", "share": 0.7}, {"name": "post", "share": 0.3},
	]
	var sim := Simulator.new(_design(), level, 2024)
	var counts := {"feed": 0, "post": 0}
	var p99_sum := {"feed": 0.0, "post": 0.0}
	var overall_sum: float = 0.0
	for i in range(100):
		var s: Snapshot = sim.step()
		var tagged: int = 0
		for ep_name in ["feed", "post"]:
			assert_true(s.endpoint_stats.has(ep_name), "tick %d: %s" % [i, ep_name])
			var st: Dictionary = s.endpoint_stats[ep_name]
			var n: int = int(st["count"])
			assert_gt(n, 0)
			tagged += n
			counts[ep_name] += n
			p99_sum[ep_name] += float(st["p99"])
			assert_lte(float(st["p50"]), float(st["p95"]))
			assert_lte(float(st["p95"]), float(st["p99"]))
		assert_eq(tagged, Tracers.COUNT)  # shares > 0 → every tracer tagged
		overall_sum += s.p99
	# 20000 draws: σ ≈ 0.3%, so a ±5pp band is comfortable.
	assert_between(float(counts["feed"]) / 20000.0, 0.65, 0.75)
	assert_between(float(counts["post"]) / 20000.0, 0.25, 0.35)
	# Same graph for both endpoints → per-endpoint p99 ≈ overall p99.
	var overall: float = overall_sum / 100.0
	for ep_name in ["feed", "post"]:
		assert_between(p99_sum[ep_name] / 100.0, overall * 0.75, overall * 1.25)


func test_no_endpoints_no_stats() -> void:
	var sim := Simulator.new(_design(), LEVEL, 2024)
	for i in range(10):
		var s: Snapshot = sim.step()
		assert_eq(s.endpoint_stats.size(), 0)  # no endpoints → nothing grouped
		assert_true(s.to_dict().has("endpoint_stats"))
