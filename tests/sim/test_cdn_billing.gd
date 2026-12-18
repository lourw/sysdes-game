extends GutTest

## CDN billing meter (docs/03 §5 CDN row, §9 $0.08/GB): the CDN reports
## gb_served per tick = edge hits × average asset size (decimal GB).
## AC3 reports only; charging cash is later economy work.


func test_gb_served_reported_per_tick() -> void:
	# client -> cdn -> app. Flat 1000 req/s static, no noise -> exact numbers.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	var level := {"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0}
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	# Hand-computed: 1000 req/s × 95% edge hits × 80 KB = 76,000 KB
	# = 0.076 decimal GB (1 GB = 1e6 KB).
	var expected: float = 1000.0 * 0.95 * 80.0 / 1000000.0
	assert_almost_eq(
		float(s.nodes["cdn"]["gb_served"]), expected, 1e-9,
		"950 edge hits × 80 KB in decimal GB"
	)
	# Billing sanity at the docs §9 price: ~0.6 cents that tick.
	assert_almost_eq(expected * 0.08, 0.00608, 1e-9, "$0.08/GB billing math")


func test_no_cdn_no_gb_key() -> void:
	# client -> app only: base report() stays {}, so no node grows a
	# gb_served key (guard: every other component's snapshot is unchanged).
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "M"})
	d.add_edge("client", "app")
	var level := {"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0}
	var sim := Simulator.new(d, level, 12345)
	var s: Snapshot = sim.step()
	assert_false(s.nodes["app"].has("gb_served"), "only the CDN reports gb_served")
