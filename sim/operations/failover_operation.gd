class_name FailoverOperation
extends Operation
## Automatic DB failover (docs/02 §Failover, docs/03:302): a crash on a DB
## Primary with `standby: true` starts this op; writes fail while the
## standby is "promoting", and PROMOTE_TICKS after the crash the standby is
## promoted and the crash window ends. Not a player action; no cost here —
## the standby was billed from run start (docs/02:145).

const PROMOTE_TICKS := 30  # ~30 s promotion, docs/03:302

var _started_at := 0
var _done_at := 0  # tick the standby takes over


func _init(node_id: String) -> void:
	kind = "failover"
	node = node_id
	phase = "promoting"


func start(sim: Simulator) -> void:
	# Called from step()'s event-loop crash_started edge, where sim.tick is
	# already the *next* tick; the failover spans from the crash tick, so
	# exactly PROMOTE_TICKS erroring ticks pass before promotion.
	_started_at = sim.tick - 1
	_done_at = _started_at + PROMOTE_TICKS


func advance(sim: Simulator) -> void:
	progress = clampf(float(sim.tick - _started_at) / float(PROMOTE_TICKS), 0.0, 1.0)
	if sim.tick < _done_at:
		return
	phase = "promoted"
	sim.promote_standby(node)
	done = true
