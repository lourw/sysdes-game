class_name SliceResult
extends RefCounted

## Win check for a finished run: p99 must hold in every WINDOW-tick window,
## the error rate is averaged over the whole run, final cash must be >= 0.
## Snapshots are Snapshot objects or their to_dict() form (JSON replays).

const WINDOW := 10


static func evaluate(snapshots: Array, level: Dictionary) -> Dictionary:
	if snapshots.is_empty():
		return {"passed": false, "reason": "no snapshots"}
	var targets: Dictionary = level.get("targets", {})
	var p99_budget: float = float(targets.get("p99_ms", INF)) / 1000.0
	var err_budget: float = float(targets.get("error_rate", INF))
	var err_total: float = 0.0
	for w0 in range(0, snapshots.size(), WINDOW):
		var peak: float = 0.0
		for i in range(w0, mini(w0 + WINDOW, snapshots.size())):
			peak = maxf(peak, _num(snapshots[i], "p99"))
			err_total += _num(snapshots[i], "error_rate")
		if peak > p99_budget:
			return {"passed": false, "reason": "p99 peaked at %.0f ms, over the %.0f ms target (window at tick %d)" % [peak * 1000.0, p99_budget * 1000.0, w0]}
	var err_rate: float = err_total / float(snapshots.size())
	if err_rate > err_budget:
		return {"passed": false, "reason": "error rate %.2f%%, over the %.2f%% target" % [err_rate * 100.0, err_budget * 100.0]}
	var cash: float = _num(snapshots[snapshots.size() - 1], "cash")
	if cash < 0.0:
		return {"passed": false, "reason": "ran out of cash ($%.2f)" % cash}
	return {"passed": true, "reason": "p99, error rate and cash all held"}


static func _num(snap: Variant, key: String) -> float:
	if snap is Dictionary:
		return float((snap as Dictionary).get(key, 0.0))
	return float((snap as Object).get(key))
