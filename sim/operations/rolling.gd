class_name RollingDeploy
extends Operation
## Rolling deploy (docs/03:298, docs/02:128): each batch of the node's
## server pool leaves the pool for one boot window and returns, so capacity
## dips by exactly one batch at a time and the deploy costs nothing extra.
## The release's effect lands when the last batch is back.

const BATCH_TICKS := ProvisionOperation.TOTAL_TICKS  # window a fresh boot pays (docs/02:116)

var _release: Release
var _batch: int = 1
var _total_batches: int = 0
var _returned: int = 0       # batches back in the pool
var _batch_started: int = 0  # tick the current batch went out
var _due: int = 0            # tick the current batch comes back


func _init(node_id: String, release: Release, batch: int) -> void:
	kind = "deploy"
	node = node_id
	phase = "draining"
	_release = release
	_batch = maxi(1, batch)


func start(sim: Simulator) -> void:
	var servers: int = sim.move_servers(node, 0)  # read current pool size
	_batch = clampi(_batch, 1, maxi(servers, 1))
	sim.move_servers(node, -_batch)  # first batch drains now
	_total_batches = int(ceil(float(servers) / float(_batch)))
	_batch_started = sim.tick
	_due = sim.tick + BATCH_TICKS


func advance(sim: Simulator) -> void:
	if sim.tick < _due:
		if phase == "draining" and sim.tick > _batch_started:
			phase = "booting"  # drained; rebooting the rest of the window
		return
	sim.move_servers(node, _batch)  # batch back in (docs/03:298)
	_returned += 1
	if _returned >= _total_batches:
		sim.apply_release(node, _release)
		phase = "in_rotation"
		progress = 1.0
		done = true
		return
	sim.move_servers(node, -_batch)  # next batch dips the same tick
	phase = "draining"
	_batch_started = sim.tick
	_due = sim.tick + BATCH_TICKS
	progress = float(_returned) / float(_total_batches)


func boot_remaining(sim: Simulator) -> int:
	return _due - sim.tick + (_total_batches - _returned - 1) * BATCH_TICKS
