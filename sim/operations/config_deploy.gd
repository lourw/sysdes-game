class_name ConfigDeploy
extends Operation
## Config deploy (docs/03 §7b): a queued, validated edge + cache-pattern
## change set rides the chosen rollout strategy — rolling dips pool capacity
## one batch at a time and the changes land only when the last batch is back
## (not at once); big bang lands at once. Costs nothing extra (docs/02:128).
## Only these two strategies can reach the op: T1 refuses the rest at queue.

const BATCH_TICKS := ProvisionOperation.TOTAL_TICKS  # window a fresh boot pays (docs/02:116)

var _big_bang: bool
var _add_edges: Array
var _remove_edges: Array
var _set_config: Dictionary
var _batch: int = 1
var _total_batches: int = 0
var _returned: int = 0       # batches back in the pool
var _batch_started: int = 0  # tick the current batch went out
var _due: int = 0            # tick the current batch comes back


func _init(node_id: String, strategy: String, batch: int, add_edges: Array,
		remove_edges: Array, set_config: Dictionary) -> void:
	kind = "config_deploy"
	node = node_id
	phase = "draining"
	_big_bang = strategy == "big_bang"
	_batch = maxi(1, batch)
	_add_edges = add_edges
	_remove_edges = remove_edges
	_set_config = set_config


func start(sim: Simulator) -> void:
	if _big_bang:  # no rollout: the changes land this tick (docs/03 §7b)
		_land(sim)
		return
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
		_land(sim)  # last batch back: the changes land (AC1)
		return
	sim.move_servers(node, -_batch)  # next batch dips the same tick
	phase = "draining"
	_batch_started = sim.tick
	_due = sim.tick + BATCH_TICKS
	progress = float(_returned) / float(_total_batches)


func boot_remaining(sim: Simulator) -> int:
	return _due - sim.tick + (_total_batches - _returned - 1) * BATCH_TICKS


func _land(sim: Simulator) -> void:
	## Land the change set atomically (T2): "" means everything applied; any
	## reason means the design raced since queue — the op ends "failed" with
	## nothing applied; it stays in action_log, so replays match.
	var why: String = sim.apply_config_changes(_add_edges, _remove_edges,
		_set_config)
	if why == "":
		phase = "in_rotation"
	else:
		phase = "failed"
	progress = 1.0
	done = true
