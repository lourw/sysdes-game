extends GutTest

## Hand-built snapshots for the first half of the debrief cause chain
## (docs/03 §10): find the first failing p99 window and pick its root node —
## the failed node with the highest ρ or backlog, or the failure at that
## moment. Targets below: 150 ms p99 => budget 0.150 s.

const TARGETS := {"p99_ms": 150}


func _snap(tick: int, p99: float, nodes: Dictionary = {}) -> Snapshot:
	var s := Snapshot.new()
	s.tick = tick
	s.p99 = p99
	s.nodes = nodes
	return s


func _run(count: int, p99: float) -> Array:
	var snaps: Array = []
	for i in range(count):
		snaps.append(_snap(i, p99))
	return snaps


func _level(extra: Dictionary = {}) -> Dictionary:
	var targets := {}
	targets.merge(TARGETS)
	targets.merge(extra)
	return {"targets": targets}


func test_no_failing_window_returns_empty() -> void:
	var res: Dictionary = CauseChain.first_failing_window(_run(20, 0.100), _level())
	assert_true(res.is_empty(), str(res))


func test_finds_window_root_and_tick() -> void:
	var snaps := _run(15, 0.100)
	snaps[12] = _snap(12, 0.160, {
		"app": {"rho": 0.5, "backlog": 0.0, "healthy": true},
		"db": {"rho": 1.4, "backlog": 400.0, "healthy": true},
	})  # window 1 (ticks 10-19), peak at tick 12
	var res: Dictionary = CauseChain.first_failing_window(snaps, _level())
	assert_eq(int(res["tick"]), 12)
	assert_eq(str(res["root"]), "db")  # highest backlog
	assert_almost_eq(float(res["p99"]), 0.160, 0.0001)


func test_crash_precedes_high_rho() -> void:
	var snaps := _run(15, 0.100)
	snaps[12] = _snap(12, 0.160, {
		"app": {"rho": 0.5, "backlog": 0.0, "healthy": false},
		"db": {"rho": 1.5, "backlog": 900.0, "healthy": true},
	})
	var res: Dictionary = CauseChain.first_failing_window(snaps, _level())
	assert_eq(str(res["root"]), "app")  # the failure at that moment wins


## --- explain(): ordered cause chain from the root to the breach ---------

const DESIGN := {
	"nodes": {"client": {}, "app": {}, "db": {}},
	"edges": [["client", "app"], ["app", "db"]],
}


func _chain_snap(tick: int, p99: float, db_healthy: bool = true) -> Snapshot:
	return _snap(tick, p99, {
		"client": {"rho": 0.5, "backlog": 0.0, "healthy": true, "response_time": 0.0},
		"app": {"rho": 0.5, "backlog": 0.0, "healthy": true, "response_time": 0.9},
		"db": {"rho": 1.4, "backlog": 400.0, "healthy": db_healthy, "response_time": 0.2},
	})


func _chain_run() -> Array:
	var snaps: Array = []
	for i in range(15):
		snaps.append(_chain_snap(i, 0.100))
	return snaps


func test_saturated_db_chain() -> void:
	# AC1: chain starts at the saturated DB, ends at the breached target.
	var snaps := _chain_run()
	snaps[12] = _chain_snap(12, 0.160)
	var res: Dictionary = CauseChain.explain(snaps, _level(), DESIGN)
	assert_eq(str(res["root"]), "db")
	assert_eq(int(res["tick"]), 12)
	var steps: Array = res["steps"]
	assert_true(steps.size() >= 2, str(steps.size()))
	assert_eq(steps[0], {"node": "db", "tick": 12, "kind": "saturation", "value": 1.4})
	# db has no outgoing edges (edges point client -> app -> db), so the
	# chain goes straight from the root to the breach.
	assert_eq(steps[steps.size() - 1], {"node": "", "tick": 12, "kind": "p99", "value": 0.160})


func test_crash_is_root_when_it_precedes() -> void:
	# AC2: db crashes from tick 8 through the breach at tick 12.
	var snaps := _chain_run()
	for i in range(8, 13):
		snaps[i] = _chain_snap(i, 0.100, false)
	snaps[12] = _chain_snap(12, 0.160, false)
	var res: Dictionary = CauseChain.explain(snaps, _level(), DESIGN)
	assert_eq(str(res["root"]), "db")
	var steps: Array = res["steps"]
	assert_eq(steps[0], {"node": "db", "tick": 12, "kind": "crash", "value": 0.0})
	assert_eq(str(steps[steps.size() - 1]["kind"]), "p99")


func test_explain_no_failure_returns_empty() -> void:
	var res: Dictionary = CauseChain.explain(_chain_run(), _level(), DESIGN)
	assert_true(res.is_empty(), str(res))
