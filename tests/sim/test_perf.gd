extends GutTest

## Perf guard (item 010 AC1): a sim tick of the sourdough slice must stay
## under 1 ms so a 60 fps frame has room left for rendering.

const LEVEL_PATH := "res://data/levels/sourdough_slice.json"
const TICKS := 600
const BUDGET_US := 1000.0


func test_slice_tick_under_1ms() -> void:
	var f := FileAccess.open(LEVEL_PATH, FileAccess.READ)
	assert_not_null(f, "slice level loads from %s" % LEVEL_PATH)
	var level: Dictionary = JSON.parse_string(f.get_as_text())
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 3})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	var sim := Simulator.new(d, level, 12345)
	var t0 := Time.get_ticks_usec()
	for t in range(TICKS):
		sim.step()
	var mean_us := float(Time.get_ticks_usec() - t0) / float(TICKS)
	print("mean slice tick: %.1f us (budget %.0f us)" % [mean_us, BUDGET_US])
	assert_lt(mean_us, BUDGET_US,
		"mean tick time %.1f us exceeds %.0f us budget" % [mean_us, BUDGET_US])
