class_name Events
extends RefCounted

## Level-scheduled crash/degrade events (docs/03 §7). Effects are pure
## functions of (id, tick) derived from the level data — nothing to restore
## at window end, so replays stay deterministic.
##
## Entry shape: {"kind": "crash"|"degrade", "node": id, "at": tick,
## "duration": ticks}, plus "factor": float in [0.0, 1.0) for degrade.
## Malformed entries are ignored.


var _crashes: Array = []  # each: [id, start, end_exclusive]
var _degrades: Array = []  # each: [id, start, end_exclusive, factor]


func _init(level: Dictionary) -> void:
	for e in level.get("events", []):
		if not (e is Dictionary):
			continue
		var entry: Dictionary = e
		var node: String = str(entry.get("node", ""))
		var at: int = int(entry.get("at", -1))
		var duration: int = int(entry.get("duration", 0))
		if node == "" or at < 0 or duration <= 0:
			continue
		var kind: String = str(entry.get("kind", ""))
		if kind == "crash":
			_crashes.append([node, at, at + duration])
		elif kind == "degrade":
			var factor: float = float(entry.get("factor", 1.0))
			if factor < 0.0 or factor >= 1.0:
				continue
			_degrades.append([node, at, at + duration, factor])


## Capacity scale for node `id` at tick `t`: crash wins, else the factor
## of the first matching degrade window, else 1.0. Windows are
## [at, at + duration).
func scale(id: String, tick: int) -> float:
	for c in _crashes:
		if str(c[0]) == id and int(c[1]) <= tick and tick < int(c[2]):
			return 0.0
	for d in _degrades:
		if str(d[0]) == id and int(d[1]) <= tick and tick < int(d[2]):
			return float(d[3])
	return 1.0


## True if a crash window for node `id` starts exactly at `tick`
## (the crash() edge; the simulator fires it once per window).
func crash_started(id: String, tick: int) -> bool:
	for c in _crashes:
		if str(c[0]) == id and int(c[1]) == tick:
			return true
	return false


## True if a crash window for node `id` ends exactly at `tick`. Windows are
## [at, at + duration), so the capacity effect is already gone this tick —
## this is the revive() edge.
func crash_ended(id: String, tick: int) -> bool:
	for c in _crashes:
		if str(c[0]) == id and int(c[2]) == tick:
			return true
	return false


## End every crash window for node `id` at `tick` (failover: promoting the
## standby ends the outage early). `end` moves to `tick` when tick < end,
## so scale() stops returning 0.0 from `tick` on. Idempotent: a window that
## already ended (end <= tick) is left alone.
func consume_crash(id: String, tick: int) -> void:
	for c in _crashes:
		if str(c[0]) == id and tick < int(c[2]):
			c[2] = tick
