extends GutTest

## Debt incident (docs/03 §7b, AC2): the first settle that leaves cash
## below zero appends exactly one "debt" incident, the run's was_in_debt
## flag sticks on from that tick forever, and going into debt does NOT
## end the run. Deterministic: tick + snapshots only.

const LEVEL := {"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9,
	"starting_cash": 1.0, "revenue_per_request": 0.0,
	"ticks_per_month": 600.0}


func _graph() -> Design:
	# client -> app S -> db M. No ops and zero revenue, so the burn per
	# tick is constant: app S $50 + db M $300 = $350/month over 600
	# ticks = 7/12 ≈ $0.5833 per tick.
	var d := Design.new()
	d.add_node("client", "client")
	d.add_node("app", "app", {"size": "S"})
	d.add_node("db", "db", {"size": "M"})
	d.add_edge("client", "app")
	d.add_edge("app", "db")
	return d


func test_first_negative_cash_fires_one_debt_event() -> void:
	# $1.00 of cash: tick 0 settles to 1 − 7/12 > 0, tick 1 to −1/12 < 0,
	# so the single "debt" record lands on tick 1 and never repeats.
	var sim := Simulator.new(_graph(), LEVEL, 12345)
	var snaps: Array = []
	for i: int in range(20):  # snapshots for ticks 0..19
		snaps.append(sim.step())
	var burn := 350.0 / 600.0  # $/tick, hand-computed above
	var debt_ticks: Array = []
	for i: int in range(snaps.size()):
		var s: Snapshot = snaps[i]
		for inc: Dictionary in s.incidents:
			if str(inc["name"]) == "debt":
				debt_ticks.append(i)
				assert_eq(int(inc["tick"]), s.tick)
				assert_almost_eq(float(inc["penalty"]), 0.0, 0.0001)
	assert_eq(debt_ticks.size(), 1)  # exactly one debt event in the run
	assert_eq(int(debt_ticks[0]), 1)  # the first tick with cash < 0
	# The flag is false before and sticky from the first negative tick on.
	for i: int in range(snaps.size()):
		var s: Snapshot = snaps[i]
		assert_eq(bool(s.was_in_debt), i >= 1, "flag at tick %d" % i)
	# The run does not stop: cash keeps burning at the same rate.
	for i: int in range(snaps.size() - 1):
		var s: Snapshot = snaps[i]
		var n: Snapshot = snaps[i + 1]
		assert_almost_eq(s.cash - (1.0 - burn * float(i + 1)), 0.0, 0.0001)
		assert_almost_eq(n.cash - s.cash, -burn, 0.0001)


func test_staying_solvent_never_flags() -> void:
	# $1000 over 20 ticks never crosses zero: no debt record, no flag.
	var level := LEVEL.duplicate(true)
	level["starting_cash"] = 1000.0
	var sim := Simulator.new(_graph(), level, 12345)
	for i: int in range(20):
		var s: Snapshot = sim.step()
		assert_gt(s.cash, 0.0)
		for inc: Dictionary in s.incidents:
			assert_ne(str(inc["name"]), "debt")
		assert_eq(bool(s.was_in_debt), false, "flag at tick %d" % i)
