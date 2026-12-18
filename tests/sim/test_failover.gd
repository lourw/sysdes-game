extends GutTest

## Automatic failover (docs/02 §Failover, docs/03:302): a crash on a DB
## Primary with `standby: true` fails writes for ~30 s, then the standby is
## promoted and the node serves writes again. Automatic: never an action.

## db S μ=500; writes cost ×3 ⇒ the app sends 100·(0.5+1.5) = 200 capacity
## units at ρ = 200/500 = 0.4: zero errors outside the crash window.
const LEVEL := {"curve": [[0, 100.0], [400, 100.0]], "read_share": 0.5,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0,
	"events": [{"kind": "crash", "node": "db", "at": 100, "duration": 1200}]}


func _client_app_db() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "S", "standby": true})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_failover_promotes_standby_after_30_ticks() -> void:
	# AC1: writes error from the crash (tick 100) through tick 129 — exactly
	# 30 ticks — then the promoted standby serves writes again at tick 130.
	var sim := Simulator.new(_client_app_db(), LEVEL, 12345)
	for i in 131:  # ticks 0..130
		var s: Snapshot = sim.step()
		var db_err: float = float(s.nodes["db"]["error_rate"])
		if s.tick == 99:
			assert_almost_eq(db_err, 0.0, 0.0001)  # healthy before the crash
		elif s.tick >= 100 and s.tick < 130:
			assert_almost_eq(db_err, 1.0, 0.0001)  # capacity 0 → all dropped
			if s.tick == 100:
				# The crash propagates, capped at 1.0 (item 102): the db
				# drops 200/200 units → 1.0; the App's propagated rate is
				# 200 error-units / 100 reqs = 2.0 → capped to 1.0; the
				# client is 100 * 1.0 / 100 = 1.0. The old 2.0 was the
				# uncapped-rate bug: unit amplification cannot make more
				# than every request fail.
				assert_almost_eq(float(s.nodes["client"]["error_rate"]),
					1.0, 0.0001)
				assert_eq(sim.operations.size(), 1)
				var op: Operation = sim.operations[0]
				assert_eq(op.kind, "failover")
				assert_eq(op.phase, "promoting")
		elif s.tick == 130:
			assert_almost_eq(db_err, 0.0, 0.0001)  # promoted, serving again
	assert_true(sim.operations.is_empty())  # op finished at the start of 130
	# Failover is automatic, never a player action.
	assert_true(sim.action_log.is_empty())


func test_short_crash_window_no_double_restore() -> void:
	# Window shorter than PROMOTE_TICKS: the crash_ended edge revives the db
	# at tick 110; the op still finishes at 130 but the safe revive must not
	# add a second server (rho would halve to 0.2).
	var level: Dictionary = LEVEL.duplicate(true)
	level["events"] = [{"kind": "crash", "node": "db", "at": 100,
		"duration": 10}]
	var sim := Simulator.new(_client_app_db(), level, 12345)
	for i in 131:  # ticks 0..130
		var s: Snapshot = sim.step()
		var db_err: float = float(s.nodes["db"]["error_rate"])
		if s.tick >= 100 and s.tick < 110:
			assert_almost_eq(db_err, 1.0, 0.0001)
		elif s.tick == 110:
			assert_almost_eq(db_err, 0.0, 0.0001)  # revived on the end edge
		elif s.tick == 130:
			assert_almost_eq(db_err, 0.0, 0.0001)
			assert_almost_eq(float(s.nodes["db"]["rho"]), 0.4, 0.01)
	assert_true(sim.operations.is_empty())  # op done at 130, servers still 1
	assert_true(sim.action_log.is_empty())
