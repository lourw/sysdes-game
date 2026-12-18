class_name Scorer
extends RefCounted

## Win check for a finished run (docs/03 §10): p99 must hold in every
## WINDOW-tick window (Chaos levels allow `grace_windows` failing windows),
## the error rate is averaged over the whole run, final cash must be >= 0.
## Passed runs earn stars per docs/02 §Stars (see the ladder below).
## Snapshots are Snapshot objects or their to_dict() form (JSON replays).

const WINDOW := 10


static func evaluate(snapshots: Array, level: Dictionary) -> Dictionary:
	if snapshots.is_empty():
		return {"passed": false, "stars": 0, "reason": "no snapshots"}
	var targets: Dictionary = level.get("targets", {})
	var p99_budget: float = float(targets.get("p99_ms", INF)) / 1000.0
	var err_budget: float = float(targets.get("error_rate", INF))
	var grace: int = int(targets.get("grace_windows", 0))
	var err_total: float = 0.0
	var failed_windows: int = 0
	var peak: float = 0.0
	var peak_window: int = 0
	for w0 in range(0, snapshots.size(), WINDOW):
		var window_peak: float = 0.0
		for i in range(w0, mini(w0 + WINDOW, snapshots.size())):
			window_peak = maxf(window_peak, _num(snapshots[i], "p99"))
			err_total += _num(snapshots[i], "error_rate")
		if window_peak > p99_budget:
			failed_windows += 1
			if failed_windows == 1:  # first failing window drives the reason
				peak = window_peak
				peak_window = w0
	if failed_windows > grace:
		return {"passed": false, "stars": 0, "reason": "p99 peaked at %.0f ms, over the %.0f ms target (window at tick %d)" % [peak * 1000.0, p99_budget * 1000.0, peak_window]}
	var err_rate: float = err_total / float(snapshots.size())
	if err_rate > err_budget:
		return {"passed": false, "stars": 0, "reason": "error rate %.2f%%, over the %.2f%% target" % [err_rate * 100.0, err_budget * 100.0]}
	var cash: float = _num(snapshots[snapshots.size() - 1], "cash")
	if cash < 0.0:
		return {"passed": false, "stars": 0, "reason": "ran out of cash ($%.2f)" % cash}
	# Stars (docs/02 §Stars): 1 pass, 2 cash >= target (default $0), 3 never
	# in debt plus survived the bonus chaos event or breached no window.
	var stars: int = 1
	if cash >= float(targets.get("cash_target", 0.0)):
		stars = 2
		var ever_in_debt: bool = false
		for i in range(snapshots.size()):
			if _num(snapshots[i], "was_in_debt") > 0.0:
				ever_in_debt = true
				break
		var has_bonus: bool = false
		if level.get("bonus_event"):  # truthy key => level has the bonus event
			has_bonus = true
		if not ever_in_debt and (has_bonus or failed_windows == 0):
			stars = 3
	return {"passed": true, "stars": stars, "reason": "p99, error rate and cash all held"}


static func _num(snap: Variant, key: String) -> float:
	if snap is Dictionary:
		return float((snap as Dictionary).get(key, 0.0))
	return float((snap as Object).get(key))
