extends GutTest

## Big-bang deploy (docs/02:127, docs/03:301): every instance of the node
## switches to the release in one tick — no capacity dip, no extra cost,
## 100% of traffic on the new version immediately (AC2).

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _two_server_app() -> Design:
	# App S = $50/month × 2 servers → burn 100/600 per tick (client free),
	# capacity 2 × μ 300 = 600.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_edge("client", "app")
	return d


func test_big_bang_switches_in_one_tick() -> void:
	# AC2: the release lands the same tick the queued action applies —
	# both servers on μ 300/0.7 at once, never a dip, and no cost.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: no action yet
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_almost_eq(s.cash, 1000.0 - 100.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "big_bang",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	s = sim.step()  # tick 1: op done in start(), switch already visible
	assert_true(sim.operations.is_empty())  # instant, like remove
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0,
		0.0001)  # both servers flipped, no dip
	assert_eq(sim.action_log.size(), 1)
	assert_eq(int(sim.action_log[0][0]), 1)
	s = sim.step()  # tick 2: effect persists, burn unchanged (no cost)
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0,
		0.0001)
	assert_almost_eq(s.cash, 1000.0 - 3.0 * 100.0 / 600.0, 0.0001)
