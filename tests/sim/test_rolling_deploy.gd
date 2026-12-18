extends GutTest

## Rolling deploy (docs/03:298, docs/02:128): each batch of the node's pool
## goes draining → booting for one boot window and returns, so capacity dips
## by exactly one batch at a time while the release lands when the last
## batch is back — and the deploy itself adds no cost (AC1, AC3).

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


func test_rolling_deploy_batch_1() -> void:
	# Batch 1 on a 2-server pool: 2 batches × 65 ticks (ProvisionOperation.
	# TOTAL_TICKS), dip of exactly one server the whole roll.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: no action yet
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "rolling",
		"batch": 1, "release": {"name": "v2.1", "cpu_reduction": 0.3}})
	s = sim.step()  # tick 1: op live, first batch drained
	assert_eq(sim.operations.size(), 1)
	var op: Operation = sim.operations[0]
	assert_eq(op.kind, "deploy")
	assert_eq(op.phase, "draining")
	assert_eq(s.nodes["app"]["booting"], [130])  # 65 + 65: two batches out
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001)
	for i in range(2, 131):  # ticks 2..130: exactly one batch out every tick
		s = sim.step()
		assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 300.0, 0.0001,
			"tick %d" % i)
		if i == 2:
			assert_eq(op.phase, "booting")  # drained; rebooting the window
		if i == 66:
			assert_eq(s.nodes["app"]["booting"], [65])  # batch swap, dip stays 1
	s = sim.step()  # tick 131: last batch back, the release lands (AC3)
	assert_true(sim.operations.is_empty())
	assert_eq(op.phase, "in_rotation")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0, 0.0001)
	# AC1: rolling adds no cost — 132 ticks at exactly the $100/month burn.
	assert_almost_eq(s.cash, 1000.0 - 132.0 * 100.0 / 600.0, 0.0001)
