extends GutTest

## Hand-built snapshots for the scoring rules of docs/03 §10: p99 must hold
## in every 10-tick window (Chaos levels allow grace_windows failures), the
## error rate is averaged over the whole run, final cash must be >= 0.
## Targets below: 150 ms p99 => budget 0.150 s.

const TARGETS := {"p99_ms": 150, "error_rate": 0.01}


func _snap(p99: float, err: float, cash: float) -> Snapshot:
	var s := Snapshot.new()
	s.p99 = p99
	s.error_rate = err
	s.cash = cash
	return s


func _run(count: int, p99: float, err: float, cash: float) -> Array:
	var snaps: Array = []
	for i in range(count):
		snaps.append(_snap(p99, err, cash))
	return snaps


func _level(extra: Dictionary = {}) -> Dictionary:
	var targets := {}
	targets.merge(TARGETS)
	targets.merge(extra)
	return {"targets": targets}


func test_empty_fails() -> void:
	var res: Dictionary = Scorer.evaluate([], _level())
	assert_false(bool(res["passed"]))


func test_clean_run_passes() -> void:
	var res: Dictionary = Scorer.evaluate(_run(30, 0.100, 0.0, 5.0), _level())
	assert_true(bool(res["passed"]), str(res["reason"]))


func test_p99_at_target_passes() -> void:
	var res: Dictionary = Scorer.evaluate([_snap(0.150, 0.0, 5.0)], _level())
	assert_true(bool(res["passed"]), str(res["reason"]))


func test_p99_breach_fails() -> void:
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[12] = _snap(0.160, 0.0, 5.0)  # window 1 (ticks 10-19)
	var res: Dictionary = Scorer.evaluate(snaps, _level())
	assert_false(bool(res["passed"]))
	assert_string_contains(str(res["reason"]), "p99")


func test_grace_windows() -> void:
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[3] = _snap(0.160, 0.0, 5.0)  # one failing window (0)
	var res: Dictionary = Scorer.evaluate(snaps, _level({"grace_windows": 1}))
	assert_true(bool(res["passed"]), str(res["reason"]))
	snaps[13] = _snap(0.160, 0.0, 5.0)  # two failing windows, grace 1
	res = Scorer.evaluate(snaps, _level({"grace_windows": 1}))
	assert_false(bool(res["passed"]))
	assert_string_contains(str(res["reason"]), "p99")
	res = Scorer.evaluate(snaps, _level({"grace_windows": 2}))
	assert_true(bool(res["passed"]), str(res["reason"]))


func test_error_rate_diluted_passes() -> void:
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[7] = _snap(0.100, 0.02, 5.0)  # mean 0.02/30 = 0.000667 <= 0.01
	var res: Dictionary = Scorer.evaluate(snaps, _level())
	assert_true(bool(res["passed"]), str(res["reason"]))


func test_error_rate_fails() -> void:
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[7] = _snap(0.100, 0.31, 5.0)  # mean 0.31/30 = 0.01033 > 0.01
	var res: Dictionary = Scorer.evaluate(snaps, _level())
	assert_false(bool(res["passed"]))
	assert_string_contains(str(res["reason"]), "error")


func test_negative_cash_fails() -> void:
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[29] = _snap(0.100, 0.0, -1.0)
	var res: Dictionary = Scorer.evaluate(snaps, _level())
	assert_false(bool(res["passed"]))
	assert_string_contains(str(res["reason"]), "cash")


# Star ladder (docs/02 §Stars): 1 pass, 2 cash >= cash_target (default $0),
# 3 never in debt plus (survived the bonus event or zero breached windows).


func test_stars_zero_when_failed() -> void:
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[12] = _snap(0.160, 0.0, 5.0)  # breached, no grace
	var res: Dictionary = Scorer.evaluate(snaps, _level())
	assert_eq(int(res["stars"]), 0)


func test_stars_default_two() -> void:
	# No cash_target => default $0, cash 5 clears it. was_in_debt caps at ★★
	# (docs/02 §Stars) so ★★★ doesn't mask the default-target boundary.
	var snaps := _run(30, 0.100, 0.0, 5.0)
	snaps[0].was_in_debt = true
	var res: Dictionary = Scorer.evaluate(snaps, _level())
	assert_eq(int(res["stars"]), 2)


func test_stars_one_below_cash_target() -> void:
	var res: Dictionary = Scorer.evaluate(_run(30, 0.100, 0.0, 10.0), _level({"cash_target": 50}))
	assert_eq(int(res["stars"]), 1)


func test_stars_two_at_cash_target() -> void:
	# Rule is >=: cash exactly at target earns ★2 (a > rule would give ★1).
	# was_in_debt caps at ★★ so the boundary isn't masked by ★★★.
	var snaps := _run(30, 0.100, 0.0, 50.0)
	snaps[0].was_in_debt = true
	var res: Dictionary = Scorer.evaluate(snaps, _level({"cash_target": 50}))
	assert_eq(int(res["stars"]), 2)


func test_stars_three() -> void:
	var res: Dictionary = Scorer.evaluate(_run(30, 0.100, 0.0, 60.0), _level({"cash_target": 50}))
	assert_eq(int(res["stars"]), 3)


func test_debt_caps_two() -> void:
	var snaps := _run(30, 0.100, 0.0, 60.0)
	snaps[4].was_in_debt = true
	var res: Dictionary = Scorer.evaluate(snaps, _level({"cash_target": 50}))
	assert_eq(int(res["stars"]), 2)


func test_bonus_buys_breach() -> void:
	var snaps := _run(30, 0.100, 0.0, 60.0)
	snaps[3] = _snap(0.160, 0.0, 60.0)  # one failed window, grace 1 => pass
	var lvl := _level({"grace_windows": 1})
	lvl["bonus_event"] = "chaos"
	var res: Dictionary = Scorer.evaluate(snaps, lvl)
	assert_true(bool(res["passed"]), str(res["reason"]))
	assert_eq(int(res["stars"]), 3)


func test_breach_without_bonus_caps_two() -> void:
	var snaps := _run(30, 0.100, 0.0, 60.0)
	snaps[3] = _snap(0.160, 0.0, 60.0)  # one failed window, grace 1 => pass
	var res: Dictionary = Scorer.evaluate(snaps, _level({"grace_windows": 1}))
	assert_true(bool(res["passed"]), str(res["reason"]))
	assert_eq(int(res["stars"]), 2)
