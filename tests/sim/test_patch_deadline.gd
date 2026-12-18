extends GutTest

## Security patch deadlines (docs/02:139, docs/03 §7): a release tagged with
## a patch satisfies it when it lands; a patch unmet at its deadline fires
## the level's incident exactly once — a one-time cash penalty plus a
## snapshot incident record (AC3). Deterministic: tick + actions only.

const LEVEL := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
	"starting_cash": 1000.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0,
	"patches": [{"name": "cve-http", "deadline": 5, "penalty": 100.0}]}


func _graph() -> Design:
	# client -> app S -> db M. No ops and zero revenue, so the burn per
	# tick is constant and the tests compare cash deltas, not prices.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_missed_deadline_fires_incident_once() -> void:
	# AC3: no tagged release lands, so the deadline tick fires once:
	# one incident record, one one-time cash penalty, then silence.
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	var snaps: Array = []
	for i: int in range(7):  # snapshots for ticks 0..6
		snaps.append(sim.step())
	var s4: Snapshot = snaps[4]
	var s5: Snapshot = snaps[5]
	var s6: Snapshot = snaps[6]
	assert_eq(s4.incidents.size(), 0)  # before the deadline: nothing yet
	assert_eq(s5.incidents.size(), 1)  # the deadline tick fires
	assert_eq(str(s5.incidents[0]["name"]), "cve-http")
	assert_eq(int(s5.incidents[0]["tick"]), 5)
	assert_almost_eq(float(s5.incidents[0]["penalty"]), 100.0, 0.0001)
	# The incident's penalty is the only difference between the burns:
	# delta(4->5) = -burn - 100, delta(5->6) = -burn.
	assert_almost_eq(s5.cash - s4.cash, (s6.cash - s5.cash) - 100.0, 0.0001)
	assert_eq(s6.incidents.size(), 0)  # fired once, never again


func test_patch_on_deadline_tick_does_not_fire() -> void:
	# AC3: a big-bang deploy tagged "cve-http" lands on tick 4, on time,
	# so nothing ever fires and cash burns at the plain rate throughout.
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	var snaps: Array = []
	for i: int in range(4):  # ticks 0..3
		snaps.append(sim.step())
	sim.queue_action({"kind": "deploy", "node": "app", "strategy": "big_bang",
		"release": {"name": "hotfix", "patch": "cve-http"}})
	for i: int in range(5):  # ticks 4..8; the deploy lands on tick 4
		snaps.append(sim.step())
	for s: Snapshot in snaps:
		assert_eq(s.incidents.size(), 0)
	# Two post-land deltas are the plain burn: no penalty anywhere.
	var d1: float = (snaps[8] as Snapshot).cash - (snaps[7] as Snapshot).cash
	var d2: float = (snaps[7] as Snapshot).cash - (snaps[6] as Snapshot).cash
	assert_almost_eq(d1, d2, 0.0001)
