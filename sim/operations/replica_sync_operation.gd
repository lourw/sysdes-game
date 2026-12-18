class_name ReplicaSyncOperation
extends Operation
## Provisions a new read-replica server with a `syncing` phase
## (docs/03:297, docs/02:118): it copies from the primary for 120 s,
## adding read load to the primary equal to 20% of the primary's
## capacity while it runs, and joins the replica's pool only when the
## copy is done — no health-check phase. Pays from order time like any
## provisioning (docs/03 §7b).

const SYNC_TICKS := 120  # replica copy time, docs/02:118
const SYNC_SHARE := 0.2  # "+20% of the primary's capacity", docs/03:297

var _primary: String = ""
var _started_at := 0
var _done_at := 0  # tick the server joins the replica's pool
var _charged := 0.0  # running cost added at start, reversed on cancel


func _init(node_id: String, primary_id: String) -> void:
	kind = "provision"
	node = node_id
	phase = "syncing"
	_primary = primary_id


func start(sim: Simulator) -> void:
	_started_at = sim.tick
	_done_at = sim.tick + SYNC_TICKS
	_charged = sim.charge_running(node)  # pays from order time (docs/03 §7b)


func advance(sim: Simulator) -> void:
	progress = clampf(float(sim.tick - _started_at) / float(SYNC_TICKS), 0.0, 1.0)
	if sim.tick < _done_at:
		return  # still copying; phase stays "syncing", no health check
	phase = "in_rotation"
	sim.add_server(node)
	done = true


func boot_remaining(_sim: Simulator) -> int:
	return _done_at - _sim.tick


func extra_load(sim: Simulator) -> Dictionary:
	# Flat replication read load on the primary while syncing (docs/03:297),
	# not scaled by progress; gone the tick the copy completes.
	if _primary == "":
		return {}
	var p: ComponentSim = sim.component(_primary)
	if p == null:
		return {}
	return {_primary: SYNC_SHARE * float(p.model.servers) * p.model.mu * p.model.capacity_scale}


func on_cancelled(sim: Simulator) -> void:
	# The node was removed while this replica synced: stop paying for it.
	sim.remove_running(node, _charged)
