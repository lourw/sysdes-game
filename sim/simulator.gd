class_name Simulator
extends RefCounted
## Minimal tick loop (docs/03-simulation-model.md §5 order, §9 numbers):
## one ComponentSim per node, driven over the topological order; each node
## splits its throughput evenly over its downstream nodes. Rates in req/s.

const APP_BOOT_TICKS := 60  # provisioning time, docs/02-core-loop.md

var action_log: Array = []  # [tick applied, action] (§1: log replays the run)
var _pending: Array = []  # actions queued since the last step
var _boots: Array = []  # {"node": id, "done": tick}, servers join at "done"
var _design: Design
var _level: Dictionary
var _rng := RandomNumberGenerator.new()
var _traffic: Traffic
var _sims: Dictionary = {}  # id -> ComponentSim, one per node
var _order: Array[String] = []
var _order_version: int = -1  # design.version that _order was computed for
var _tick: int = 0
var _prev_resp: Dictionary = {}  # id -> last tick's response_time (docs/03 §3)
var _cash: float = 0.0
var _monthly: float = 0.0  # Σ running costs, $/month (§9)


func _init(design: Design, level: Dictionary, rng_seed: int) -> void:
	_design = design
	_level = level
	_rng.seed = rng_seed
	_traffic = Traffic.new(level, rng_seed)
	for id in design.nodes:
		var n: Dictionary = design.nodes[id]
		_sims[id] = ComponentRegistry.create(str(n["type"]), n, _level)
		_monthly += float(_sims[id].monthly_cost) \
			* float(int(n.get("count", 1)))
	_cash = float(level.get("starting_cash", 0.0))
	_order = design.topo_order()
	_order_version = design.version


func queue_action(action: Dictionary) -> void:
	## Logged and applied at the start of the next step() (§1 replay rule).
	_pending.append(action)


func _apply_actions() -> void:
	for action in _pending:
		action_log.append([_tick, action])
		if str(action.get("kind", "")) != "add_app":
			continue
		var id: String = str(action.get("node", ""))
		if not _sims.has(id):
			continue
		var n: Dictionary = _design.nodes[id]
		_monthly += float(_sims[id].monthly_cost)  # pays now
		_boots.append({"node": id, "done": _tick + APP_BOOT_TICKS})
	_pending.clear()


func _advance_boots() -> Dictionary:
	# Servers whose boot finished join now; return id -> [ticks_left, ...].
	var boots: Dictionary = {}
	var still: Array = []
	for b in _boots:
		var id: String = str(b["node"])
		if int(b["done"]) <= _tick:
			_sims[id].model.servers += 1
		else:
			still.append(b)
			var left: Array = boots.get(id, [])
			left.append(int(b["done"]) - _tick)
			boots[id] = left
	_boots = still
	return boots


func step() -> Snapshot:
	_apply_actions()
	if _design.version != _order_version:  # graph changed (docs/03:176)
		_order = _design.topo_order()
		_order_version = _design.version
		for nid in _design.nodes:  # defensive: nodes added mid-run
			if not _sims.has(nid):
				var n: Dictionary = _design.nodes[nid]
				_sims[nid] = ComponentRegistry.create(str(n["type"]), n, _level)
	var boots: Dictionary = _advance_boots()
	var snap := Snapshot.new()
	snap.tick = _tick
	_tick += 1
	var incoming: Dictionary = {}
	var emitted: float = 0.0
	for id in _design.nodes:
		var src: ComponentSim = _sims[id]
		if src.is_source():
			incoming[id] = src.source_rate(snap.tick, _traffic)
			emitted += incoming[id]
	var errors: float = 0.0
	for id in _order:
		var sim: ComponentSim = _sims[id]
		var in_rate: float = float(incoming.get(id, 0.0))
		# Backpressure (docs/03 §3): Little's Law cap from the previous tick's
		# response time; tick 0 has none, so it starts uncapped (the lag is
		# documented). cap = mc * servers / prev_rt is C × min(1, mc/in_flight)
		# evaluated at the binding point.
		var cap: float = INF
		var mc: int = sim.max_concurrency()
		var prev_rt: float = float(_prev_resp.get(id, 0.0))
		if mc > 0 and prev_rt > 0.0 and in_rate > 0.0:
			cap = float(mc) * float(sim.model.servers) / prev_rt
		var res: Dictionary = sim.model.step(in_rate, 1.0, cap)
		res["effective_capacity"] = cap
		res["healthy"] = true
		res["booting"] = boots.get(id, [])
		res["latency"] = sim.base_latency + float(res["wait"])
		snap.nodes[id] = res
		errors += float(res["dropped"])
		var downs: Array[String] = _design.downstream(id)
		var fwd: Array[String] = sim.forward_classes()
		if not fwd.is_empty():
			# Per-class feedback: which classes have no accepting
			# downstream this tick (docs/03 §3).
			var downs_types: Dictionary = {}
			for d in downs:
				downs_types[d] = str(_design.nodes[d]["type"])
			res["unroutable"] = Router.unroutable(fwd, downs_types)
		# Start-of-tick warmth: shares are read before this node warms.
		var shares: Dictionary = sim.outbound_shares(downs, _sims)
		if downs.is_empty():
			if not sim.is_sink():
				errors += float(res["throughput"])  # unroutable
		else:
			for d in downs:
				var rate: float = float(res["throughput"]) * (
					float(shares[d]) if shares.has(d)
					else sim.edge_multiplier(_sims[d]) / downs.size()
				)
				snap.edges["%s>%s" % [id, d]] = rate
				incoming[d] = float(incoming.get(d, 0.0)) + rate
		sim.warm(in_rate)  # once per node, sinks included
	_backward_pass(snap)
	# Next tick's backpressure cap reads this tick's response times (docs/03 §3).
	_prev_resp.clear()
	for nid in snap.nodes:
		_prev_resp[nid] = float(snap.nodes[nid]["response_time"])
	snap.error_rate = errors / emitted if emitted > 0.0 else 0.0
	snap.p99 = _p99(snap.nodes)
	# §8 economy: successful requests earn, running costs burn every tick.
	var tpm: float = float(_level.get("ticks_per_month", INF))
	_cash += (emitted - errors) * float(_level.get("revenue_per_request", 0.0)) \
		- _monthly / tpm
	snap.cash = _cash
	return snap


func _backward_pass(snap: Snapshot) -> void:
	# docs/03 §2: responses flow backward in reverse topological order. Each
	# node's response time = own latency + traffic-weighted average downstream
	# response time; error rate = (own errors + propagated downstream errors)
	# over its own rate. Own errors = drops + unroutable throughput.
	var resp: Dictionary = {}  # id -> response time this tick
	var err: Dictionary = {}   # id -> error rate this tick
	for i in range(_order.size() - 1, -1, -1):
		var id: String = _order[i]
		if not snap.nodes.has(id):
			continue
		var node: Dictionary = snap.nodes[id]
		var downs: Array[String] = _design.downstream(id)
		var wsum: float = 0.0
		var w_resp: float = 0.0
		var w_err: float = 0.0
		for d in downs:
			var w: float = float(snap.edges.get("%s>%s" % [id, d], 0.0))
			wsum += w
			# A decoupling downstream (Queue) passes only its own latency
			# to callers, never what happens behind it (docs/03 §3 Queue row).
			var d_resp: float = float(snap.nodes[d]["latency"]) \
				if snap.nodes.has(d) and _sims[d].decouples_callers() \
				else float(resp.get(d, 0.0))
			w_resp += w * d_resp
			w_err += w * float(err.get(d, 0.0))
		var own_errors: float = float(node["dropped"])
		if downs.is_empty() and not _sims[id].is_sink():
			own_errors += float(node["throughput"])  # unroutable
		var down_resp: float = w_resp / wsum if wsum > 0.0 else 0.0
		var response_time: float = float(node["latency"]) + down_resp
		var rate: float = float(node["rate"])
		var error_rate: float = (own_errors + w_err) / rate if rate > 0.0 else 0.0
		node["response_time"] = response_time
		node["error_rate"] = error_rate
		resp[id] = response_time
		err[id] = error_rate
	# Timeouts (docs/03:210): a client counts requests whose end-to-end
	# response time exceeds its timeout as `timeout` errors. Counted after
	# the pass, so they never propagate downstream, and nothing here changes
	# any rate: the requests still consumed capacity on the way.
	for cid in _order:
		if not (_sims[cid] is ClientSim) or not snap.nodes.has(cid):
			continue
		var cnode: Dictionary = snap.nodes[cid]
		var tmo: float = (_sims[cid] as ClientSim).timeout
		var crate: float = float(cnode["rate"])
		var timed: float = crate if float(cnode["response_time"]) > tmo else 0.0
		cnode["timeout_errors"] = timed
		cnode["error_rate"] = (
			(float(cnode["error_rate"]) * crate + timed) / crate
			if crate > 0.0 else 0.0)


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
		best_at[id] = float(_sims[id].base_latency) \
			+ 4.6 * float(nodes[id]["wait"]) + branch
		p99 = maxf(p99, best_at[id])
	return p99
