class_name CauseChain
extends RefCounted

## First half of the debrief cause chain (docs/03 §10): find the first
## failing p99 window of a run and pick its root node — the failed node
## with the highest ρ or backlog, or the failure at that moment. Pure
## data in, data out; the UI turns the result into text. Snapshots are
## Snapshot objects or their to_dict() form (JSON replays), like Scorer.


static func first_failing_window(snapshots: Array, level: Dictionary) -> Dictionary:
	var targets: Dictionary = level.get("targets", {})
	var p99_budget: float = float(targets.get("p99_ms", INF)) / 1000.0
	for w0 in range(0, snapshots.size(), Scorer.WINDOW):
		var peak: float = 0.0
		var peak_i: int = w0
		for i in range(w0, mini(w0 + Scorer.WINDOW, snapshots.size())):
			var p: float = _num(snapshots[i], "p99")
			if p > peak:
				peak = p
				peak_i = i
		if peak > p99_budget:  # grace_windows don't matter: the window failed
			return {
				"tick": int(_num(snapshots[peak_i], "tick")),
				"root": _root(snapshots[peak_i]),
				"p99": peak,
			}
	return {}


## Root of the breach seen in one snapshot: an unhealthy node wins (the
## failure at that moment), else the highest backlog, else the highest ρ;
## ties go to the lexicographically smallest id, and a node that is healthy
## with backlog and ρ at 0 never wins. Returns "" when no node qualifies.
## Ordered cause chain for the first failing window (docs/03 §10): root
## cause first — the crash when one precedes the breach, else the root's
## saturation — walking the design's edges from the root downstream, and
## always ending at the breached p99 target. Steps are
## {"node": id, "tick": t, "kind": k, "value": v} dicts; the UI formats them.
static func explain(snapshots: Array, level: Dictionary, design: Dictionary) -> Dictionary:
	var w: Dictionary = first_failing_window(snapshots, level)
	if w.is_empty():
		return {}
	var tick: int = int(w["tick"])
	var root: String = str(w["root"])
	var snap: Variant = snapshots[mini(tick, snapshots.size() - 1)]
	var nodes: Dictionary = _nodes(snap)
	var steps: Array = []
	if root != "":  # no qualifying root (T1) => only the breach step
		if _crashed_before(snapshots, tick, root):
			steps.append({"node": root, "tick": tick, "kind": "crash", "value": 0.0})
		else:
			var rho: float = float((nodes.get(root, {}) as Dictionary).get("rho", 0.0))
			steps.append({"node": root, "tick": tick, "kind": "saturation", "value": rho})
		var path: Array = _path(root, design, snap)
		for i in range(1, path.size()):
			var n: Dictionary = nodes.get(str(path[i]), {})
			var backlog: float = float(n.get("backlog", 0.0))
			if backlog > 0.0:
				steps.append({"node": str(path[i]), "tick": tick, "kind": "backlog", "value": backlog})
			else:
				var rt: float = float(n.get("response_time", 0.0))
				steps.append({"node": str(path[i]), "tick": tick, "kind": "response", "value": rt})
	steps.append({"node": "", "tick": tick, "kind": "p99", "value": float(w["p99"])})
	return {"root": root, "tick": tick, "steps": steps}


## Walk from the root downstream (edges point the way requests travel):
## at each node take the outgoing edge with the highest rate in the
## breach snapshot (ties -> first in edge order) until none is left.
static func _path(root: String, design: Dictionary, snap: Variant) -> Array:
	var edges: Array = design.get("edges", [])
	var rates: Dictionary = {}
	if snap is Dictionary:
		rates = (snap as Dictionary).get("edges", {})
	elif snap is Object:
		rates = (snap as Object).get("edges")
	var path: Array = [root]
	var seen: Dictionary = {root: true}
	var cur: String = root
	var nxt: String = _next_node(cur, edges, rates)
	while nxt != "" and not seen.has(nxt):
		path.append(nxt)
		seen[nxt] = true
		cur = nxt
		nxt = _next_node(cur, edges, rates)
	return path


## Highest-rate outgoing edge target from cur in this snapshot's edge
## rates; ties go to the first in edge order; "" when cur has none.
static func _next_node(cur: String, edges: Array, rates: Dictionary) -> String:
	var best: String = ""
	var best_rate: float = 0.0
	var found: bool = false
	for e in edges:
		if str((e as Array)[0]) != cur:
			continue
		var to: String = str((e as Array)[1])
		var rate: float = float(rates.get("%s>%s" % [cur, to], 0.0))
		if not found or rate > best_rate:
			found = true
			best_rate = rate
			best = to
	return best


## True when the root was unhealthy at or before the breach tick.
static func _crashed_before(snapshots: Array, tick: int, root: String) -> bool:
	for i in range(0, mini(tick, snapshots.size() - 1) + 1):
		var n: Dictionary = _nodes(snapshots[i]).get(root, {})
		if not n.is_empty() and not bool(n.get("healthy", true)):
			return true
	return false


static func _nodes(snap: Variant) -> Dictionary:
	if snap is Dictionary:
		return (snap as Dictionary).get("nodes", {})
	return (snap as Object).get("nodes")


static func _root(snap: Variant) -> String:
	var nodes: Dictionary = {}
	if snap is Dictionary:
		nodes = (snap as Dictionary).get("nodes", {})
	elif snap is Object:
		nodes = (snap as Object).get("nodes")
	var ids: Array = nodes.keys()
	ids.sort()
	for id in ids:
		var n: Dictionary = nodes[id]
		if not bool(n.get("healthy", true)):
			return str(id)
	var best: String = ""
	var best_val: float = 0.0
	for id in ids:
		var backlog: float = float((nodes[id] as Dictionary).get("backlog", 0.0))
		if backlog > best_val:
			best_val = backlog
			best = str(id)
	if best != "":
		return best
	best_val = 0.0
	for id in ids:
		var rho: float = float((nodes[id] as Dictionary).get("rho", 0.0))
		if rho > best_val:
			best_val = rho
			best = str(id)
	return best


static func _num(snap: Variant, key: String) -> float:
	if snap is Dictionary:
		return float((snap as Dictionary).get(key, 0.0))
	return float((snap as Object).get(key))
