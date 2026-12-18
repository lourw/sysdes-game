class_name ProvisionOperation
extends Operation
## Adds one server to an existing node's pool (docs/03 §7b "Provision
## node", docs/02:116): "booting" -> "health_check" -> "in_rotation".
## Pays from the moment it is ordered; carries traffic only after the
## LB health check joins it to the pool.

const BOOT_TICKS := 60  # provisioning time, docs/02-core-loop.md
const HEALTH_CHECK_TICKS := 5  # LB detection delay, same value as LbSim.HEALTH_CHECK_DELAY (docs/03:223)
const TOTAL_TICKS := BOOT_TICKS + HEALTH_CHECK_TICKS

var _started_at := 0
var _done_at := 0  # tick the server joins rotation, spans both phases
var _charged := 0.0  # running cost added at start, reversed on cancel


func _init(node_id: String) -> void:
	kind = "provision"
	node = node_id
	phase = "booting"


func start(sim: Simulator) -> void:
	_started_at = sim.tick
	_done_at = sim.tick + TOTAL_TICKS
	_charged = sim.charge_running(node)  # pays from order time (docs/03 §7b)


func advance(sim: Simulator) -> void:
	progress = clampf(float(sim.tick - _started_at) / float(TOTAL_TICKS), 0.0, 1.0)
	if sim.tick < _done_at:
		if phase == "booting" and sim.tick >= _started_at + BOOT_TICKS:
			phase = "health_check"  # booted; LB detection delay runs (docs/03:284)
		return
	phase = "in_rotation"
	sim.add_server(node)
	done = true


func boot_remaining(_sim: Simulator) -> int:
	return _done_at - _sim.tick


func on_cancelled(sim: Simulator) -> void:
	# The node was removed while this server booted: stop paying for it.
	# No-op when remove_node_now already refunded the node's whole bucket
	# (remove queued the same tick it started, or right after start).
	sim.remove_running(node, _charged)
