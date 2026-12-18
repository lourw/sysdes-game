extends GutTest

## Restore from backup (docs/02 §Failover, AC2): a crash on a DB Primary
## with **no standby** keeps writes failing for the whole crash window —
## the window's duration *is* the restore from backup — then the primary
## is back. The ~30 s promotion path exists only with a standby.

## db S μ=500; writes cost ×3 ⇒ the app sends 100·(0.5+1.5) = 200 capacity
## units at ρ = 200/500 = 0.4: zero errors outside the crash window.
const LEVEL := {"curve": [[0, 100.0], [400, 100.0]], "read_share": 0.5,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0,
	"events": [{"kind": "crash", "node": "db", "at": 50, "duration": 180}]}


func _client_app_db() -> Design:
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "S"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_restore_keeps_writes_failing_until_window_ends() -> void:
	# AC2: writes error from the crash (tick 50) through tick 229 — the
	# window is [50, 230), 180 dead ticks — then the restored primary
	# serves writes again on the very first tick after the window ends.
	var sim := Simulator.new(_client_app_db(), LEVEL, 12345)
	for i in 231:  # ticks 0..230
		var s: Snapshot = sim.step()
		var db_err: float = float(s.nodes["db"]["error_rate"])
		if s.tick == 49:
			assert_almost_eq(db_err, 0.0, 0.0001)  # healthy before the crash
		elif s.tick >= 50 and s.tick < 230:
			assert_almost_eq(db_err, 1.0, 0.0001)  # capacity 0 → all dropped
		elif s.tick == 230:
			# Clean recovery, no backlog carry-over: the capacity-0 branch
			# never accumulates (node_model.gd), so the first tick back is
			# already at nominal load.
			assert_almost_eq(db_err, 0.0, 0.0001)
			assert_almost_eq(float(s.nodes["db"]["rho"]), 0.4, 0.01)


func test_restore_creates_no_failover_operation() -> void:
	# Without a `standby` key the simulator never appends a FailoverOperation
	# (simulator.gd gates the edge on standby), so the only path back is the
	# restore at the end of the crash window.
	var sim := Simulator.new(_client_app_db(), LEVEL, 12345)
	for i in 231:  # ticks 0..230
		var s: Snapshot = sim.step()
		if s.tick >= 50 and s.tick <= 230:
			assert_true(sim.operations.is_empty())


func test_restore_is_not_a_player_action() -> void:
	# Restore from backup is automatic, like failover: never an action.
	var sim := Simulator.new(_client_app_db(), LEVEL, 12345)
	var last: Snapshot = null
	for i in 231:
		last = sim.step()
	assert_eq(last.tick, 230)
	assert_true(sim.action_log.is_empty())
