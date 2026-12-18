class_name BlueGreenDeploy
extends Operation
## Blue-green deploy (docs/03:299, docs/02:129): a second pool is billed at
## full running cost while the old pool keeps serving, so capacity never
## dips, then at the switch the LB moves 100% of traffic to the new pool in
## one tick. The old pool retires after a bake window, ending the 2× fleet
## cost; that window is the rollback window T2 uses.

const RETIRE_TICKS := 30  # switch → retire bake window; tunable (§9 style)

var _release: Release
var _charged := 0.0  # green pool's running cost, reversed at retire/cancel
var _started_at := 0
var _switch_at := 0
var _retire_at := 0


func _init(node_id: String, release: Release) -> void:
	kind = "deploy"
	node = node_id
	phase = "booting"
	_release = release


func start(sim: Simulator) -> void:
	_started_at = sim.tick
	# The aggregate model has one pool per node, so the second pool is a
	# cost and a timing window: bill N green servers, one per call.
	var n: int = sim.move_servers(node, 0)  # read current pool size
	for i in range(n):
		_charged += sim.charge_running(node)  # 2× fleet cost from this tick
	# The green pool pays the same boot+health-check window as a provision.
	_switch_at = sim.tick + ProvisionOperation.TOTAL_TICKS


func advance(sim: Simulator) -> void:
	if sim.tick < _switch_at:
		# Old pool still serves everything: capacity never dips (docs/03:299).
		progress = clampf(float(sim.tick - _started_at)
			/ float(ProvisionOperation.TOTAL_TICKS), 0.0, 1.0)
		return
	if phase == "booting":
		# The switch: release lands, 100% of traffic on the green pool
		# this very tick (docs/03:299).
		sim.apply_release(node, _release)
		phase = "switched"
		_retire_at = sim.tick + RETIRE_TICKS
		progress = 1.0
		return
	if sim.tick < _retire_at:
		return  # bake window; both pools still pay
	sim.remove_running(node, _charged)  # old pool retires, cost back to 1×
	phase = "in_rotation"
	progress = 1.0
	done = true


func rollback(sim: Simulator) -> void:
	## Rollback = switch back (docs/03:299): 100% of traffic returns to the
	## old release this tick and the green pool stops paying. Called at most
	## once per op (the simulator dispatches only to live ones).
	if phase == "switched":
		# Undo the release this very tick; before the switch it was never
		# applied, so there is nothing to switch back.
		sim.apply_release(node, _release.undo())
	sim.remove_running(node, _charged)  # stop paying for the green pool
	_charged = 0.0  # on_cancelled then refunds nothing
	phase = "rolled_back"
	done = true


func boot_remaining(sim: Simulator) -> int:
	## Traffic joins the green pool at the switch; -1 after it.
	if sim.tick >= _switch_at:
		return -1
	return _switch_at - sim.tick


func on_cancelled(sim: Simulator) -> void:
	# The node was removed mid-deploy: stop paying for the green pool.
	# No-op when remove_node_now already refunded the node's whole bucket.
	sim.remove_running(node, _charged)
