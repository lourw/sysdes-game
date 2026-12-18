extends GutTest

## Latency → conversion (docs/02 "Latency hurts conversion", docs/03 §8):
## revenue is multiplied by 1.0 while p95 stays at or under the client's
## latency threshold, then falls linearly to a floor. Absent client fields
## (threshold INF, slope 0, floor 0) keep revenue exactly as before.


func test_conversion_curve() -> void:
	# AC1, hand-computed: 1.0 by default and exactly at the threshold,
	# then 1 − 0.01 per ms above it, clamped at the floor.
	assert_eq(Economy.conversion(120.0, {}), 1.0)  # no client fields
	assert_eq(Economy.conversion(100.0, {"latency_threshold_ms": 100.0}), 1.0)
	assert_almost_eq(  # 1 − 0.01 × (150 − 100) = 0.5
		Economy.conversion(150.0,
			{"latency_threshold_ms": 100.0, "conversion_slope": 0.01}),
		0.5, 1e-9)
	assert_almost_eq(  # 1 − 0.01 × (200 − 100) = 0.0, floor 0
		Economy.conversion(200.0,
			{"latency_threshold_ms": 100.0, "conversion_slope": 0.01}),
		0.0, 1e-9)
	assert_almost_eq(  # 1 − 0.01 × 9900 = −98 → floored at 0.2
		Economy.conversion(10000.0, {"latency_threshold_ms": 100.0,
			"conversion_slope": 0.01, "conversion_floor": 0.2}),
		0.2, 1e-9)


const LEVEL := {
	"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0,
	"ticks_per_month": 600.0, "starting_cash": 100.0,
	"business_model": "ads",
	"endpoints": [{"name": "feed", "share": 1.0, "action": "ad_view"}],
	# revenue only: both runs share revenue_per_view, run 2 adds the
	# conversion fields.
	"client": {"revenue_per_view": 0.01},
}

# Per-tick burn, identical in both runs — same graph and numbers as
# test_cdn_charged_in_a_run: 100/600 running + 0.076 GB × $0.08 usage.
const BURN := 100.0 / 600.0 + 0.076 * 0.08


func _graph() -> Design:
	# client -> cdn -> app (M), the graph of test_cdn_charged_in_a_run.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("cdn", "cdn")
	d.add_node("app", "app", {"size": "M"})
	d.add_edge("client", "cdn")
	d.add_edge("cdn", "app")
	return d


func test_step_multiplies_revenue_by_conversion() -> void:
	# Same seed ⇒ same p95 and same burn in both runs, so run 2's cash
	# delta differs from run 1's by exactly (1 − conversion) × revenue.
	var sim1 := Simulator.new(_graph(), LEVEL, 12345)
	var s1: Snapshot = sim1.step()
	var level2: Dictionary = LEVEL.duplicate(true)
	(level2["client"] as Dictionary).merge({
		"latency_threshold_ms": 0.0, "conversion_slope": 0.02,
		"conversion_floor": 0.5,
	})
	var sim2 := Simulator.new(_graph(), level2, 12345)
	var s2: Snapshot = sim2.step()
	assert_almost_eq(s2.p95, s1.p95, 1e-9)  # same seed ⇒ same p95
	assert_eq(s1.conversion, 1.0)  # defaults: revenue untouched
	var expected: float = maxf(0.5, 1.0 - 0.02 * (s1.p95 * 1000.0))
	assert_almost_eq(s2.conversion, expected, 1e-9)
	# delta = conversion × revenue − BURN, so revenue = delta + BURN and
	# the runs' difference is exactly (1 − conversion) × revenue.
	var delta1: float = s1.cash - 100.0
	var delta2: float = s2.cash - 100.0
	assert_gt(delta1 + BURN, 0.0)  # run 1 earned money that run 2 lost
	assert_lt(delta2, delta1)  # conversion < 1 ⇒ strictly less cash
	assert_almost_eq(delta1 - delta2,
		(1.0 - s2.conversion) * (delta1 + BURN), 0.0001)

