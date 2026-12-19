extends GutTest

## Economy (docs/03 §8): every tick settles revenue minus running costs
## (every node, booting ones included) minus usage charges (CDN GB,
## queue msgs). All numbers hand-computed.


func test_running_costs_burn() -> void:
	# $370/month over 600 ticks burns 370/600 with no revenue or usage.
	var e := Economy.new({"starting_cash": 100.0, "ticks_per_month": 600.0})
	e.monthly = 370.0
	e.settle(0.0, 0.0)
	assert_almost_eq(e.cash, 100.0 - 370.0 / 600.0, 1e-9,
		"running costs burn every tick")


func test_cdn_usage() -> void:
	# 1000 req/s × 95% edge hits × 80 KB = 0.076 decimal GB at $0.08/GB.
	var c: ComponentSim = ComponentRegistry.create("cdn", {}, {})
	c.report({"throughput": 1000.0})
	var sims := {"cdn": c}
	assert_almost_eq(Economy.usage_charge(sims),
		1000.0 * 0.95 * 80.0 / 1000000.0 * 0.08, 1e-12,
		"CDN GB billed at $0.08/GB")


func test_queue_usage() -> void:
	# 500,000 msgs at $0.40 per million = $0.20.
	var q: ComponentSim = ComponentRegistry.create("queue", {}, {})
	q.report({"throughput": 500000.0})
	var sims := {"queue": q}
	assert_almost_eq(Economy.usage_charge(sims), 0.20, 1e-9,
		"queue msgs billed at $0.40 per million")


func test_cdn_charged_in_a_run() -> void:
	# client -> cdn -> app (M, $100/month), flat 1000 req/s, no revenue.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	var level := {
		"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0,
		"ticks_per_month": 600.0, "starting_cash": 100.0,
	}
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	# Hand-computed: 100 − 100/600 running − 0.076 GB × $0.08 usage.
	assert_almost_eq(s.cash, 100.0 - 100.0 / 600.0 - 0.076 * 0.08, 1e-9,
		"CDN GB usage charged against cash")


func test_booting_server_and_queue_charged() -> void:
	# client -> app (S, $50) -> queue ($30) -> worker ($40), flat 100 req/s.
	# The level's one enqueue endpoint (share 1.0) is the whole load: the
	# class-routed App sends the queue all 100 jobs/s (item 104).
	# An add_app on the app is queued before the only step, so the booting
	# second server ($50) counts this tick too: $170/month total.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("queue", "queue")
	d.add_node("worker", "worker")
	d.add_edge("client", "app")
	d.add_edge("app", "queue")
	d.add_edge("queue", "worker")
	var level := {
		"curve": [[0, 100.0], [300, 100.0]], "read_share": 1.0,
		"ticks_per_month": 600.0, "starting_cash": 100.0,
		"endpoints": [
			{"name": "POST /job", "share": 1.0,
				"work": [{"op": "enqueue", "job": "process"}]},
		],
	}
	var sim := Simulator.new(d, level, 12345)
	sim.queue_action({"kind": "add_app", "node": "app"})
	var s: Snapshot = sim.step()
	var msgs: float = float(s.nodes["queue"]["msgs_served"])
	assert_gt(msgs, 0.0, "queue served messages this tick")
	assert_almost_eq(s.cash, 100.0 - 170.0 / 600.0 - msgs * 0.40 / 1000000.0,
		1e-9, "booting server and queue msgs both charged")
