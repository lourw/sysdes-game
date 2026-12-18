extends GutTest

## Canary deploy (docs/02:130, docs/03:300): traffic to the new version
## steps 5% → 25% → 100%, each stage one 65-tick boot window, then the
## release lands fully (AC1). The canary rides the existing pool, so it
## costs nothing extra.

const LEVEL := {"curve": [[0, 400.0], [300, 400.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}

const BAD_LEVEL := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _stack_with_db() -> Design:
	# Rate 100 ≪ app S capacity 300; the db sink keeps unroutable traffic
	# out of the error count.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func _two_server_app() -> Design:
	# App S = $50/month × 2 servers → burn 100/600 per tick (client free),
	# capacity 2 × μ 300 = 600.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S", "count": 2})
	d.add_edge("client", "app")
	return d


func test_canary_steps_5_25_100() -> void:
	# AC1: 5% stage from tick 1, 25% from tick 66, landed at tick 131.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: no action yet
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "canary",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	s = sim.step()  # tick 1: 5% stage starts; μ = 300 × (1 + 0.05/0.7·0.3)
	assert_eq(sim.operations.size(), 1)
	var op: Operation = sim.operations[0]
	assert_eq(op.kind, "deploy")
	assert_eq(op.phase, "canary_5")
	assert_eq(s.nodes["app"]["booting"], [130])  # 65 more + 65 to 100%
	assert_almost_eq(float(s.nodes["app"]["rho"]),
		400.0 / (600.0 * (1.0 + 0.05 * (1.0 / 0.7 - 1.0))), 0.0001)  # 280/429
	s = sim.step()  # ticks 2..64: still the 5% stage
	for i: int in range(63):
		s = sim.step()
	assert_eq(op.phase, "canary_5")  # tick 65: one tick short of the switch
	assert_almost_eq(float(s.nodes["app"]["rho"]), 280.0 / 429.0, 0.0001)
	s = sim.step()  # tick 66: 25% stage; μ = 300 × (1 + 0.25/0.7·0.3)
	assert_eq(op.phase, "canary_25")
	assert_eq(s.nodes["app"]["booting"], [65])
	assert_almost_eq(float(s.nodes["app"]["rho"]),
		400.0 / (600.0 * (1.0 + 0.25 * (1.0 / 0.7 - 1.0))), 0.0001)  # 56/93
	for i: int in range(64):
		s = sim.step()  # ticks 67..130: still the 25% stage
	assert_eq(op.phase, "canary_25")
	assert_almost_eq(float(s.nodes["app"]["rho"]), 56.0 / 93.0, 0.0001)
	s = sim.step()  # tick 131: release lands, bit-identical to big-bang
	assert_true(sim.operations.is_empty())
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0,
		0.0001)  # 7/15
	assert_almost_eq(s.cash, 1000.0 - 132.0 * 100.0 / 600.0, 0.0001)  # 978
	assert_eq(sim.action_log.size(), 1)
	assert_eq(int(sim.action_log[0][0]), 1)


func test_halt_at_5_percent_returns_to_old() -> void:
	# AC2 (docs/02:130-132): halting at the 5% stage returns all traffic to
	# the old version the same tick; the release never lands.
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "canary",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	var s: Snapshot = sim.step()  # tick 1: 5% stage
	assert_almost_eq(float(s.nodes["app"]["rho"]), 280.0 / 429.0, 0.0001)
	sim.queue_action({"kind": "halt_deploy", "node": "app"})
	s = sim.step()  # tick 2: halted; both ops drop, μ back to pre-deploy
	assert_true(sim.operations.is_empty())
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	for i: int in range(8):
		s = sim.step()  # ticks 3..10: release never lands
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_almost_eq(s.cash, 1000.0 - 11.0 * 100.0 / 600.0, 0.0001)  # no halt charge
	assert_eq(sim.action_log.size(), 2)
	assert_eq(int(sim.action_log[0][0]), 1)
	assert_eq(int(sim.action_log[1][0]), 2)


func test_halt_at_25_percent_returns_to_old() -> void:
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "canary",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	var s: Snapshot = sim.step()  # tick 1
	for i: int in range(69):
		s = sim.step()  # ticks 2..70: inside the 25% stage
	assert_almost_eq(float(s.nodes["app"]["rho"]), 56.0 / 93.0, 0.0001)
	sim.queue_action({"kind": "halt_deploy", "node": "app"})
	s = sim.step()  # tick 71: old μ restored the same tick
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 / 600.0, 0.0001)
	assert_true(sim.operations.is_empty())


func test_halt_after_done_is_log_only() -> void:
	# No live CanaryDeploy on the node: the halt is log-only (out of scope
	# for halting rolling/big-bang too).
	var sim := Simulator.new(_two_server_app(), LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "canary",
		"release": {"name": "v2.1", "cpu_reduction": 0.3}})
	var s: Snapshot = sim.step()  # tick 1
	for i: int in range(130):
		s = sim.step()  # ticks 2..131: release landed at tick 131
	assert_true(sim.operations.is_empty())
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0,
		0.0001)
	sim.queue_action({"kind": "halt_deploy", "node": "app"})
	s = sim.step()  # tick 132: landed release untouched
	assert_almost_eq(float(s.nodes["app"]["rho"]), 400.0 * 0.7 / 600.0,
		0.0001)
	assert_true(sim.operations.is_empty())
	assert_eq(sim.action_log.size(), 2)


func test_canary_bad_release_scales_with_stage() -> void:
	# AC1: the mixed pool carries the error rate blended by the canary
	# weight, so a 5% canary of a 40%-error release hurts 2% of traffic
	# (docs/03:300-301), not all of it.
	var sim := Simulator.new(_stack_with_db(), BAD_LEVEL, 12345)
	var s: Snapshot = sim.step()  # tick 0: clean pool
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "canary",
		"release": {"name": "v2.2-bad", "error_rate": 0.4}})
	s = sim.step()  # tick 1: 5% stage → 0.05 × 0.4 = 2% of traffic
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.02, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["errored"]), 2.0, 0.0001)
	assert_almost_eq(s.error_rate, 0.02, 0.0001)
	for i: int in range(65):
		s = sim.step()  # ticks 2..66: 25% stage from tick 66
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.1, 0.0001)
	for i: int in range(65):
		s = sim.step()  # ticks 67..131: release lands fully at tick 131
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.4, 0.0001)


func test_halt_clears_canary_errors() -> void:
	# Halting a bad-release canary restores the pre-deploy error rate the
	# same tick; the release never lands.
	var sim := Simulator.new(_stack_with_db(), BAD_LEVEL, 12345)
	sim.step()  # tick 0
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "canary",
		"release": {"name": "v2.2-bad", "error_rate": 0.4}})
	var s: Snapshot = sim.step()  # tick 1: 5% stage hurts 2%
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.02, 0.0001)
	sim.queue_action({"kind": "halt_deploy", "node": "app"})
	s = sim.step()  # tick 2: halted; error rate back to pre-deploy
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["errored"]), 0.0, 0.0001)
	for i: int in range(5):
		s = sim.step()  # ticks 3..7: release never lands
	assert_almost_eq(float(s.nodes["app"]["error_rate"]), 0.0, 0.0001)
	assert_almost_eq(float(s.nodes["app"]["errored"]), 0.0, 0.0001)
