extends GutTest
## PerfProbe tests (item 010 AC2): fixed frame deltas report every 5 s as
## "perf: avg X ms, worst Y ms, dots N" in the label, with hand-computed
## averages, and perf mode forces an exact dot count on the DotLayer.


func _probe() -> PerfProbe:
	var probe := PerfProbe.new()
	add_child_autofree(probe)
	probe.set_process(false)  # the test feeds deltas, not the frame loop
	return probe


func test_reports_average_and_worst() -> void:
	var probe := _probe()
	probe.record(1.0)
	probe.record(2.0)
	assert_eq(probe.text, "", "no report before the 5 s window closes")
	probe.record(2.0)  # window: 1000, 2000, 2000 ms -> avg 1666.67, worst 2000
	assert_eq(probe.text, "perf: avg 1666.67 ms, worst 2000.00 ms, dots 0")
	probe.record(0.5)
	assert_eq(probe.text, "perf: avg 1666.67 ms, worst 2000.00 ms, dots 0",
		"the window resets; the next report needs another 5 s of deltas")


func test_reports_dot_count_with_forced_dots() -> void:
	var layer := DotLayer.new()
	layer.force_dots = 2000
	add_child_autofree(layer)
	layer.set_edges([
		{"from": Vector2.ZERO, "to": Vector2.RIGHT, "rate": 700.0},
		{"from": Vector2.ZERO, "to": Vector2.UP, "rate": 300.0},
	])
	assert_eq(layer.visible_dots(), 2000, "perf mode forces exactly 2,000 dots")
	assert_eq(layer.dots_on_edge(0), 1400, "forced dots stay proportional to rate")
	var probe := _probe()
	probe.layer = layer
	for d in [1.0, 1.0, 3.0]:  # avg 1666.67 ms, worst 3000 ms
		probe.record(d)
	assert_eq(probe.text, "perf: avg 1666.67 ms, worst 3000.00 ms, dots 2000")
