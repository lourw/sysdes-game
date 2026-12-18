extends GutTest

## Bad releases (docs/03:301): a release with an error_rate makes the node
## that ran it error X% of the requests it serves — they still consume
## capacity but never go downstream. Big-bang lands the rate on the whole
## node, so a 40% bad release hurts 40% of that node's traffic.

const LEVEL := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _chain() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_clean_release_errors_nothing() -> void:
	# Default error_rate 0.0: nothing errors, snapshot fields exist.
	var sim := Simulator.new(_chain(), LEVEL, 12345)
	var s: Snapshot = sim.step()
	assert_almost_eq(float(s.nodes["app"]["errored"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)


func test_bad_release_big_bang() -> void:
	# Hand-computed at rate 100 with no drops (app S capacity 300 ≫ 100,
	# db gets only what survives): 40% of the app's served requests error,
	# only the surviving 60 reach the db.
	var sim := Simulator.new(_chain(), LEVEL, 12345)
	sim.step()  # tick 0: clean
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "big_bang",
		"release": {"name": "v2.2-bad", "error_rate": 0.4}})
	var s: Snapshot = sim.step()  # tick 1: release landed on app
	assert_almost_eq(float(s.nodes["app"]["errored"]), 40.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.4, 0.0001)
	assert_almost_eq(s.error_rate, 0.4, 0.0001)  # 40 of 100 emitted
	# Errors never reach the db: the edge carries the surviving 60 scaled
	# by the pre-existing read/write amp 0.9 + 3×0.1 = 1.2 (app_sim.gd),
	# not the 100 × 1.2 = 120 a working release would send.
	assert_almost_eq(float(s.edges["app>db"]), 72.0, 0.0001)
