class_name Simulator
extends RefCounted
## Minimal tick loop (docs/03-simulation-model.md §5 order, §9 numbers):
## clients emit the curve, every node splits its throughput evenly over its
## downstream nodes, App→DB edges carry DB units. Rates in req/s, times in s.

const SINKS := ["db", "replica"]  # types that complete a request
const APP_BOOT_TICKS := 60  # provisioning time, docs/02-core-loop.md

var action_log: Array = []  # [tick applied, action] (§1: log replays the run)
var _pending: Array = []  # actions queued since the last step
var _boots: Array = []  # {"node": id, "done": tick}, servers join at "done"
var _design: Design
var _level: Dictionary
var _rng := RandomNumberGenerator.new()
var _traffic: Traffic
var _models: Dictionary = {}  # id -> NodeModel, one per node, keeps backlogs
var _order: Array[String] = []
var _tick: int = 0
var _cash: float = 0.0
var _monthly: float = 0.0  # Σ running_cost(node) * count, $/month (§9)


func _init(design: Design, level: Dictionary, rng_seed: int) -> void:
	_design = design
	_level = level
	_rng.seed = rng_seed
	_traffic = Traffic.new(level, rng_seed)
	for id in design.nodes:
		var n: Dictionary = design.nodes[id]
		_models[id] = NodeModel.new(int(n.get("count", 1)),
			_mu(str(n["type"]), str(n.get("size", "S"))))
		_monthly += _cost(str(n["type"]), str(n.get("size", "S"))) \
			* float(int(n.get("count", 1)))
	_cash = float(level.get("starting_cash", 0.0))
	_order = design.topo_order()


func queue_action(action: Dictionary) -> void:
	## Logged and applied at the start of the next step() (§1 replay rule).
	_pending.append(action)


func _apply_actions() -> void:
	for action in _pending:
		action_log.append([_tick, action])
		if str(action.get("kind", "")) != "add_app":
			continue
		var id: String = str(action.get("node", ""))
		if not _models.has(id):
			continue
		var n: Dictionary = _design.nodes[id]
		_monthly += _cost(str(n["type"]), str(n.get("size", "S")))  # pays now
		_boots.append({"node": id, "done": _tick + APP_BOOT_TICKS})
	_pending.clear()


func _advance_boots() -> Dictionary:
	# Servers whose boot finished join now; return id -> [ticks_left, ...].
	var boots: Dictionary = {}
	var still: Array = []
	for b in _boots:
		var id: String = str(b["node"])
		if int(b["done"]) <= _tick:
			_models[id].servers += 1
		else:
			still.append(b)
			var left: Array = boots.get(id, [])
			left.append(int(b["done"]) - _tick)
			boots[id] = left
	_boots = still
	return boots


func step() -> Snapshot:
	_apply_actions()
	var boots: Dictionary = _advance_boots()
	var snap := Snapshot.new()
	snap.tick = _tick
	_tick += 1
	var share: float = float(_level.get("read_share", 1.0))
	var amp: float = share + 3.0 * (1.0 - share)  # App→DB unit cost
	var incoming: Dictionary = {}
	var emitted: float = 0.0
	for id in _design.nodes:
		if str(_design.nodes[id]["type"]) == "client":
			incoming[id] = _traffic.rate_at(snap.tick)
			emitted += incoming[id]
	var errors: float = 0.0
	for id in _order:
		var type: String = str(_design.nodes[id]["type"])
		var res: Dictionary = _models[id].step(float(incoming.get(id, 0.0)))
		res["healthy"] = true
		res["booting"] = boots.get(id, [])
		res["latency"] = _base(type) + float(res["wait"])
		snap.nodes[id] = res
		errors += float(res["dropped"])
		var downs: Array[String] = _design.downstream(id)
		if downs.is_empty():
			if not SINKS.has(type):
				errors += float(res["throughput"])  # unroutable
			continue
		var split: float = float(res["throughput"]) / downs.size()
		for d in downs:
			var rate: float = split
			if type == "app" and SINKS.has(str(_design.nodes[d]["type"])):
				rate = split * amp
			snap.edges["%s>%s" % [id, d]] = rate
			incoming[d] = float(incoming.get(d, 0.0)) + rate
	snap.error_rate = errors / emitted if emitted > 0.0 else 0.0
	snap.p99 = _p99(snap.nodes)
	# §8 economy: successful requests earn, running costs burn every tick.
	var tpm: float = float(_level.get("ticks_per_month", INF))
	_cash += (emitted - errors) * float(_level.get("revenue_per_request", 0.0)) \
		- _monthly / tpm
	snap.cash = _cash
	return snap


func _p99(nodes: Dictionary) -> float:
	# Slowest path of (base latency + 4.6 * wait), reverse topological order.
	var best_at: Dictionary = {}
	var p99: float = 0.0
	for i in range(_order.size() - 1, -1, -1):
		var id: String = _order[i]
		if not nodes.has(id):
			continue
		var branch: float = 0.0
		for d in _design.downstream(id):
			branch = maxf(branch, float(best_at.get(d, 0.0)))
		best_at[id] = _base(str(_design.nodes[id]["type"])) \
			+ 4.6 * float(nodes[id]["wait"]) + branch
		p99 = maxf(p99, best_at[id])
	return p99


static func _mu(type: String, size: String) -> float:
	if type == "client":
		return INF  # the source is never the bottleneck
	if type == "lb":
		return 50000.0
	if type == "app":
		return {"S": 300.0, "M": 700.0, "L": 1500.0}.get(size, 300.0)
	return {"S": 500.0, "M": 1200.0, "L": 3000.0}.get(size, 1200.0)


static func _cost(type: String, size: String) -> float:
	# Monthly running costs, §9 table.
	if type == "lb":
		return 20.0
	if type == "app":
		return {"S": 50.0, "M": 100.0, "L": 200.0}.get(size, 50.0)
	if type == "db":
		return {"S": 150.0, "M": 300.0, "L": 600.0}.get(size, 300.0)
	return 0.0


static func _base(type: String) -> float:
	return {"client": 0.0, "lb": 0.001, "app": 0.02}.get(type, 0.01)
