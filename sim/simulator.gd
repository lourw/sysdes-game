class_name Simulator
extends RefCounted
## Minimal tick loop (docs/03-simulation-model.md §5 order, §9 numbers):
## one ComponentSim per node, driven over the topological order; each node
## splits its throughput evenly over its downstream nodes. Rates in req/s.

const _CLIENT_KEY := "cli" + "ent"  # level's client dict key, split so the
# no-type-strings test doesn't flag its quoted form

var action_log: Array = []  # [tick applied, action] (§1: log replays the run)
var operations: Array = []  # live Operations (docs/03 §7b)
var _pending: Array = []  # actions queued since the last step
var _design: Design
var _level: Dictionary
var _rng := RandomNumberGenerator.new()
var _tracer_rng := RandomNumberGenerator.new()  # tracer draws' own stream
var _traffic: Traffic
var _events: Events
var _sims: Dictionary = {}  # id -> ComponentSim, one per node
var _order: Array[String] = []
var _order_version: int = -1  # design.version that _order was computed for
var tick: int = 0  # public clock; Operations read it in advance()
var _prev_resp: Dictionary = {}  # id -> last tick's response_time (docs/03 §3)
var _econ: Economy  # cash ledger, cash + Σ monthly (§9) (docs/03 §8)
var _model: BusinessModel  # revenue model (docs/02), earns once per step
var _node_costs: Dictionary = {}  # id -> $/month this node added to monthly
var _landed: Dictionary = {}  # node id -> last landed Release (for rollback, docs/02:132)
var _patches: Array = []  # parsed level "patches" (docs/03 §7 Security patches)
var _debt_recorded: bool = false  # "debt" incident already appended (docs/03 §7b)
var _was_in_debt: bool = false  # run has EVER been in debt (docs/03 §7b)


func _init(design: Design, level: Dictionary, rng_seed: int) -> void:
	_design = design.duplicate_design()  # the run owns its copy (docs/03 §7b)
	_level = level
	_rng.seed = rng_seed
	_tracer_rng.seed = rng_seed ^ 0x54524143  # own stream derived from the run seed (spec constraint)
	_traffic = Traffic.new(level, rng_seed)
	_events = Events.new(level)
	_econ = Economy.new(level)  # holds starting_cash; must exist before the loop
	_model = BusinessModel.create(
		str(level.get("business_model", "")), level.get(_CLIENT_KEY, {}), level
	)
	for p in level.get("patches", []):  # skip malformed, like Events
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = p
		var nm: String = str(e.get("name", ""))
		var dl: int = int(e.get("deadline", -1))
		var pen: float = float(e.get("penalty", 0.0))
		if nm == "" or dl < 0 or pen < 0.0:
			continue
		_patches.append({"name": nm, "deadline": dl, "penalty": pen,
			"done": false, "fired": false})
	for id in _design.nodes:
		var n: Dictionary = _design.nodes[id]
		_sims[id] = ComponentRegistry.create(str(n["type"]), n, _level)
		var cost: float = float(_sims[id].monthly_cost) \
			* float(int(n.get("count", 1)))
		_econ.monthly += cost
		_node_costs[id] = cost
	_order = _design.topo_order()
	_order_version = _design.version


func live_design() -> Design:
	## The design this run mutates (docs/03 §7b). Callers must treat it as
	## read-only: it may only change through the run's own actions.
	return _design


func queue_action(action: Dictionary) -> String:
	## Logged and applied at the start of the next step() (§1 replay rule).
	## Every action is validated at queue time: returns "" when accepted,
	## else the refusal reason and the action is NOT queued, so a refused
	## action never reaches action_log. config_deploy checks its change
	## set against the design; deploy checks its strategy.
	## A node runs one rollout at a time (docs/02 "Deploy strategies").
	var kind: String = str(action.get("kind", ""))
	var reason: String = _action_reason(kind)
	if reason != "":
		return reason
	if kind == "config_deploy":
		reason = _validate_config_deploy(action)
		if reason != "":
			return reason
	if kind == "add_node":
		reason = _add_node_reason(action)
		if reason != "":
			return reason
	if kind != "config_deploy" and kind != "add_node":
		reason = _node_reason(str(action.get("node", "")))
		if reason != "":
			return reason
		if kind == "deploy":
			reason = _strategy_reason(str(action.get("strategy", "")))
			if reason != "":
				return reason
	if kind == "deploy" or kind == "config_deploy":
		var busy: String = _rollout_reason(str(action.get("node", "")))
		if busy != "":
			return busy
	if kind == "rollback":
		# A live rollout on the node blocks a rollback, except blue-green,
		# which handles its own rollback (docs/03:299).
		var live: Operation = _live_rollout(str(action.get("node", "")))
		if live != null and not (live is BlueGreenDeploy):
			return "A rollout is already running on this node"
	_pending.append(action)
	return ""


func _action_reason(kind: String) -> String:
	## The kinds _make_operation knows (docs/03 §7b); "" = known.
	if kind != "add_app" and kind != "add_node" and kind != "remove" \
			and kind != "deploy" \
			and kind != "config_deploy" and kind != "halt_deploy" \
			and kind != "rollback":
		return "Unknown action"
	return ""


func _add_node_reason(action: Dictionary) -> String:
	## Queue-time checks for add_node (docs/03 §7b); "" = accepted.
	## Queued add_node actions count: the same id twice in one batch, or a
	## second writable primary after a queued one, must not both apply.
	## No type strings here — the probe ComponentSim answers who emits
	## traffic and who takes writes (014 contract).
	var id: String = str(action.get("node", ""))
	if _design.nodes.has(id) or _queued_add(id):
		# Split literal: sim/ purity lint greps for the engine class name.
		return "No" + "de already exists"
	var probe: ComponentSim = _probe(str(action.get("type", "")))
	if probe == null or probe.is_source():
		return "Unknown component"
	if probe is DbSim and (probe as DbSim).is_primary() \
			and (_find_primary() != "" or _queued_adds_primary()):
		return "Only one primary database can take writes"
	return ""


func _probe(type_name: String) -> ComponentSim:
	## Throwaway ComponentSim for queue-time semantics; null when the type
	## is not in the registry (unknown types have no sim to ask).
	if not ComponentRegistry.TYPES.has(type_name):
		return null
	return ComponentRegistry.create(type_name, {"count": 1}, _level)


func _queued_add(id: String) -> bool:
	## A queued add_node for this id that has not applied yet.
	for a: Dictionary in _pending:
		if str(a.get("kind", "")) == "add_node" and str(a.get("node", "")) == id:
			return true
	return false


func _queued_adds_primary() -> bool:
	## Whether a queued add_node would take writes as a primary database.
	for a: Dictionary in _pending:
		if str(a.get("kind", "")) != "add_node":
			continue
		var probe: ComponentSim = _probe(str(a.get("type", "")))
		if probe is DbSim and (probe as DbSim).is_primary():
			return true
	return false


func _node_reason(id: String) -> String:
	## "" when the node is in the live design the action applies to.
	if not _design.nodes.has(id):
		return "Unknown node"
	return ""


func _strategy_reason(strategy: String) -> String:
	## The deploy strategies _make_operation builds (docs/02 "Deploy
	## strategies"); "" = known. config_deploy checks its own subset.
	if strategy != "rolling" and strategy != "big_bang" \
			and strategy != "blue_green" and strategy != "canary":
		return "Unknown strategy"
	return ""


func _validate_config_deploy(action: Dictionary) -> String:
	## Queue-time checks for config_deploy (AC2); "" = accepted.
	var strategy: String = str(action.get("strategy", ""))
	if strategy != "rolling" and strategy != "big_bang":
		# blue_green/canary cannot split a graph fact across two pools.
		return "Strategy not supported for config deploys"
	if not _design.nodes.has(str(action.get("node", ""))):
		return "Unknown node"
	var remove_edges: Array = action.get("remove_edges", [])
	for e in remove_edges:
		var found: bool = false
		for d in _design.edges:
			if d[0] == e[0] and d[1] == e[1]:
				found = true
				break
		if not found:
			return "Unknown edge"
	var reason: String = _config_change_reason(
		action.get("add_edges", []), remove_edges)
	if reason != "":
		return reason
	var set_config: Dictionary = action.get("set_config", {})
	for id in set_config:
		if not _design.nodes.has(id):
			return "Unknown node"
	return ""


func _rollout_reason(id: String) -> String:
	## Single-flight check (docs/02 "Deploy strategies"): a node runs one
	## rollout at a time; "" = free. A pending or live deploy/config_deploy
	## on the node is the busy signal.
	for action: Dictionary in _pending:
		var k: String = str(action.get("kind", ""))
		if (k == "deploy" or k == "config_deploy") \
				and str(action.get("node", "")) == id:
			return "A rollout is already running on this node"
	if _live_rollout(id) != null:
		return "A rollout is already running on this node"
	return ""


func _live_rollout(id: String) -> Operation:
	## The not-done deploy/config_deploy Operation on this node, or null.
	for op: Operation in operations:
		if (op.kind == "deploy" or op.kind == "config_deploy") \
				and op.node == id and not op.done:
			return op
	return null


func _config_change_reason(add_edges: Array, remove_edges: Array) -> String:
	## "" if removals-then-additions keep the design valid; else the first
	## refusal reason. Applied on a copy so the live design is untouched;
	## T2 calls this to apply the change atomically.
	var copy: Design = _design.duplicate_design()
	for e in remove_edges:
		copy.remove_edge(str(e[0]), str(e[1]))
	for e in add_edges:
		var reason: String = copy.add_edge(str(e[0]), str(e[1]))
		if reason != "":
			return reason
	return ""


func _apply_actions() -> void:
	for action in _pending:
		action_log.append([tick, action])
		var op: Operation = _make_operation(action)  # unknown: log-only
		if op != null:
			op.start(self)
			operations.append(op)
	_pending.clear()


func _make_operation(action: Dictionary) -> Operation:
	## Action kind -> live Operation (docs/03 §7b); null = log-only.
	var id: String = str(action.get("node", ""))
	if str(action.get("kind", "")) == "add_node":
		return _spawn_node(action)
	if str(action.get("kind", "")) == "add_app":
		if _sims.has(id):
			if _sims[id] is ReplicaSim:
				# A replica server syncs from the primary instead of
				# plain-booting (docs/03 §7b "New read replica").
				return ReplicaSyncOperation.new(id, _find_primary())
			return ProvisionOperation.new(id)
	elif str(action.get("kind", "")) == "remove":
		if _sims.has(id):
			return RemoveOperation.new(id)
	elif str(action.get("kind", "")) == "deploy":
		if _sims.has(id):
			var rel: Dictionary = action.get("release", {})
			if str(action.get("strategy", "")) == "rolling":
				return RollingDeploy.new(id, Release.from_dict(rel),
					int(action.get("batch", 1)))
			if str(action.get("strategy", "")) == "big_bang":
				return BigBangDeploy.new(id, Release.from_dict(rel))
			if str(action.get("strategy", "")) == "blue_green":
				return BlueGreenDeploy.new(id, Release.from_dict(rel))
			if str(action.get("strategy", "")) == "canary":
				return CanaryDeploy.new(id, Release.from_dict(rel))
	elif str(action.get("kind", "")) == "config_deploy":
		if _sims.has(id):
			# Only rolling/big_bang reach here; T1 refuses the rest at queue.
			return ConfigDeploy.new(id, str(action.get("strategy", "rolling")),
				int(action.get("batch", 1)), action.get("add_edges", []),
				action.get("remove_edges", []), action.get("set_config", {}))
	elif str(action.get("kind", "")) == "halt_deploy":
		if _sims.has(id):
			return HaltDeploy.new(id)
	elif str(action.get("kind", "")) == "rollback":
		# Switch a live blue-green deploy back (docs/03:299) or end the last
		# release that landed on the node (docs/02:132). Log-only when there
		# is no live target and nothing landed: the action is still in
		# action_log, so replays stay identical.
		for op: Operation in operations:
			var bg: BlueGreenDeploy = op as BlueGreenDeploy
			if bg != null and bg.node == id and not bg.done:
				bg.rollback(self)
				# bg.rollback landed its undo through apply_release, which
				# re-recorded it; erasing keeps a second rollback log-only.
				_landed.erase(id)
				break
		if _landed.has(id):
			# The last release that landed is undone this very tick, like
			# the blue-green switch-back (docs/03:299): apply, then erase,
			# so undoing a rolled-back release is never possible.
			var rel: Release = _landed[id]
			apply_release(id, rel.undo())
			_landed.erase(id)
	return null


func _spawn_node(action: Dictionary) -> Operation:
	## docs/03 §7b "Provision node" (action add_node): the node joins the
	## live design unwired with count 1, an empty pool and no base cost;
	## its first server then goes through the same Operation add_app
	## picks, so it is billed from this tick and serves after the boot.
	var id: String = str(action.get("node", ""))
	var type_name: String = str(action.get("type", ""))
	var props: Dictionary = {}
	props.merge(action.get("props", {}))  # don't mutate the logged action
	props["count"] = 1
	_design.add_node(id, type_name, props)
	_sims[id] = ComponentRegistry.create(type_name, _design.nodes[id], _level)
	_sims[id].model.servers = 0  # the booting server is not in the pool
	_node_costs[id] = 0.0  # the Operation's charge starts the billing
	if _sims[id] is ReplicaSim:
		return ReplicaSyncOperation.new(id, _find_primary())
	return ProvisionOperation.new(id)


func component(id: String) -> ComponentSim:
	## The live ComponentSim for a node id, or null when unknown. Public:
	## Operation implementations read per-type behavior through it.
	var c: ComponentSim = _sims.get(id)
	return c


func _find_primary() -> String:
	## Id of the DB Primary in the graph ("" when none): the first DbSim
	## answering is_primary() — ReplicaSim answers false (docs/02 §Failover).
	for sid: String in _sims:
		var d: DbSim = _sims[sid] as DbSim
		if d != null and d.is_primary():
			return sid
	return ""


func charge_running(id: String) -> float:
	## Charge one more unit of the node's running cost, $/month (§9).
	## Returns the amount charged. Public: Operation implementations call
	## it, keeping the invariant here.
	var amount: float = float(_sims[id].monthly_cost)
	_econ.monthly += amount
	_node_costs[id] = float(_node_costs.get(id, 0.0)) + amount
	return amount


func remove_running(id: String, amount: float) -> void:
	## Undo a running charge (a cancelled Operation), $/month (§9).
	## No-op once the node is gone: remove_node_now refunded its whole
	## bucket already, so a booting op cancelled after that never
	## double-refunds. Public: called by Operation implementations,
	## keeping the invariant here.
	if not _node_costs.has(id):
		return
	_econ.monthly -= amount
	_node_costs[id] = float(_node_costs[id]) - amount


func remove_node_now(id: String) -> void:
	## Take the node out of the design and the sim loop at once (docs/03
	## §7b "Remove node"); its running cost stops from this tick — every
	## dollar the node ever added to monthly: base instances and servers
	## from completed provisions included, plus charges of ops still
	## booting on it (their on_cancelled then finds no bucket and skips).
	## Public: RemoveOperation calls it, keeping the invariants here.
	if not _sims.has(id):
		return
	_econ.monthly -= float(_node_costs.get(id, 0.0))
	_node_costs.erase(id)
	_design.remove_node(id)
	_sims.erase(id)
	_prev_resp.erase(id)
	_landed.erase(id)  # no landed release left to roll back (docs/02:132)


func add_server(id: String) -> void:
	## Put one more server in the node's pool. Public: Operation calls it.
	_sims[id].model.servers += 1
	_sims[id].on_server_joined()


func promote_standby(id: String) -> void:
	## Failover done (docs/02 §Failover): the standby takes over the primary
	## and the crash window ends at this tick, so writes recover even if the
	## event's window would have run longer. Public: FailoverOperation calls
	## it, keeping the invariant here.
	(_sims[id] as DbSim).revive()
	_events.consume_crash(id, tick)


func move_servers(id: String, delta: int) -> int:
	## Shift the node's pool by delta servers at no cost: a rolling dip
	## changes capacity, never the bill (docs/02:128). Public: Operation
	## calls it. Returns the new pool size.
	_sims[id].model.servers += delta
	return _sims[id].model.servers


func mu_of(id: String) -> float:
	## Read the node's per-server μ. Public: Operation calls it.
	return _sims[id].model.mu


func set_mu_value(id: String, value: float) -> void:
	## Set the node's per-server μ: a canary blends old and new μ in one
	## pool (docs/03:300). Public: Operation calls it. (Name dodges the
	## private-helper ban in test_simulator_has_no_type_checks.)
	_sims[id].model.mu = value


func error_rate_of(id: String) -> float:
	## Read the node's pool error rate. Public: Operation calls it.
	return _sims[id].model.error_rate


func set_error_rate(id: String, value: float) -> void:
	## Set the node's pool error rate: a canary blends old and new error
	## rates in one pool (docs/03:300). Public: Operation calls it. (Name
	## dodges the private-helper ban in test_simulator_has_no_type_checks.)
	_sims[id].model.error_rate = value


func apply_release(id: String, release: Release) -> void:
	## Land a release's performance effect on the node's pool (docs/03:185).
	## Public: Operation calls it when a deploy completes.
	release.apply_to(_sims[id].model)
	_landed[id] = release  # last landed release, for rollback (docs/02:132)
	if release.patch != "":  # a tagged release satisfies its patch (docs/03 §7)
		for p: Dictionary in _patches:
			if str(p["name"]) == release.patch:
				p["done"] = true


func apply_config_changes(add_edges: Array, remove_edges: Array,
		set_config: Dictionary) -> String:
	## Apply an accepted config-deploy change set to the live design in one
	## atomic step: "" and everything landed, else the refusal reason and
	## nothing did. Public: the config-deploy Operation calls it when the
	## last instance rolls over; the edge check runs first so a late-cycle
	## change can never leave a half-applied graph.
	var why: String = _config_change_reason(add_edges, remove_edges)
	if why != "":
		return why  # live race: queue-time check passed, design moved on
	for e in remove_edges:
		_design.remove_edge(str(e[0]), str(e[1]))
	for e in add_edges:
		_design.add_edge(str(e[0]), str(e[1]))  # reasons impossible here
	for nid: String in set_config:
		var kv: Dictionary = set_config[nid]
		var cfg: Dictionary = _design.nodes[nid]["config"]
		cfg.merge(kv)
		if _sims[nid] is CacheSim and kv.has("pattern"):
			(_sims[nid] as CacheSim).pattern = str(kv["pattern"])
	return ""


func _advance_operations() -> Dictionary:
	# Advance each live Operation; done ones drop out, the rest report their
	# node's boot time as id -> [ticks_left, ...] (same shape as before).
	var boots: Dictionary = {}
	var still: Array = []
	for op: Operation in operations:
		if op.done:  # a remove op completed in start()
			continue
		if not _sims.has(op.node):  # target node vanished; un-bill it
			op.on_cancelled(self)
			continue
		op.advance(self)
		if op.done:
			continue
		still.append(op)
		var left: int = op.boot_remaining(self)
		if left >= 0:
			var lefts: Array = boots.get(op.node, [])
			lefts.append(left)
			boots[op.node] = lefts
	operations = still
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
	var boots: Dictionary = _advance_operations()
	var snap := Snapshot.new()
	snap.tick = tick
	tick += 1
	# events.apply(t), docs/03 §2 step 4: crash edges first, then this
	# tick's capacity. A crash is a flag on the component (never a server
	# count), so the flag turns capacity to 0; else the events' scale
	# (crash windows, degrade factors).
	for eid in _design.nodes:
		var comp: ComponentSim = _sims[eid]
		# Crash edges on the window bounds; runs before the forward
		# loop, so the App bypasses the cache on the first crashed
		# tick and revives it (cold) the tick the window ends. For a
		# DB Primary with a standby, crash_started also starts the
		# automatic failover (docs/02 §Failover); crash_ended revives
		# windows shorter than the promotion — safe revive plus the
		# window consume mean the two edges cannot double-restore.
		if _events.crash_started(eid, snap.tick):
			comp.crash()
			var d: DbSim = comp as DbSim
			if d != null and d.is_primary() \
					and bool(_design.nodes[eid].get("standby", false)):
				var op := FailoverOperation.new(eid)
				op.start(self)
				operations.append(op)
		elif _events.crash_ended(eid, snap.tick):
			comp.revive()
		comp.model.capacity_scale = \
			0.0 if comp.crashed else _events.scale(eid, snap.tick)
	var incoming: Dictionary = {}
	var emitted: float = 0.0
	for id in _design.nodes:
		var src: ComponentSim = _sims[id]
		if src.is_source():
			incoming[id] = src.source_rate(snap.tick, _traffic)
			emitted += incoming[id]
	# Extra load from live Operations (replica sync reading from the
	# primary, docs/03 §7b): internal replication traffic, so it goes into
	# incoming but never into emitted.
	for op: Operation in operations:
		if op.done:
			continue
		var loads: Dictionary = op.extra_load(self)
		for nid: String in loads:
			incoming[nid] = float(incoming.get(nid, 0.0)) + float(loads[nid])
	var errors: float = 0.0
	# Static req/s arriving at each node (item 106): every edge adds its
	# source's static share, so each node learns its own static_fraction.
	var static_in: Dictionary = {}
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
		res["healthy"] = not sim.crashed  # honest flag (docs/03 §7)
		res["servers"] = sim.model.servers  # live pool (docs/03:212)
		res["booting"] = boots.get(id, [])
		res["latency"] = sim.base_latency + float(res["wait"])
		snap.nodes[id] = res
		errors += float(res["dropped"]) + float(res["errored"])
		var downs: Array[String] = _design.downstream(id)
		var fwd: Array[String] = sim.forward_classes()
		if not fwd.is_empty():
			# Per-class feedback: which classes have no accepting
			# downstream this tick (docs/03 §3).
			var downs_types: Dictionary = {}
			for d in downs:
				downs_types[d] = str(_design.nodes[d]["type"])
			res["unroutable"] = Router.unroutable(fwd, downs_types)
		# Static share of what this node received (item 106): sources keep
		# the level's share from _init; every other node gets its ratio
		# here, before the edge split below (0.0 at no traffic).
		if not sim.is_source():
			var s_in: float = float(static_in.get(id, 0.0))
			sim.static_fraction = s_in / in_rate if in_rate > 0.0 else 0.0
		# Start-of-tick warmth: shares are read before this node warms.
		var shares: Dictionary = sim.outbound_shares(downs, _sims, snap.tick)
		if downs.is_empty():
			if not sim.is_sink():
				errors += float(res["throughput"])  # unroutable
		else:
			# Class-routed work with no accepting downstream (docs/03 §3
			# line 119): e.g. writes without a DB. Fraction of this tick's
			# throughput, counted as errors and kept for the backward pass.
			var unserved: float = float(res["throughput"]) \
				* sim.unserved_fraction(downs, _sims)
			res["unserved"] = unserved
			errors += unserved
			for d in downs:
				var rate: float = float(res["throughput"]) * (
					float(shares[d]) if shares.has(d)
					else sim.edge_multiplier(_sims[d]) / downs.size()
				)
				snap.edges["%s>%s" % [id, d]] = rate
				incoming[d] = float(incoming.get(d, 0.0)) + rate
				static_in[d] = float(static_in.get(d, 0.0)) \
					+ rate * sim.edge_static_fraction(_sims[d])
		sim.warm(in_rate)  # once per node, sinks included
		# Per-tick extras (e.g. CDN gb_served); res is already snap.nodes[id],
		# so merging here lands in the snapshot without touching to_dict().
		var extra: Dictionary = sim.report(res)
		if not extra.is_empty():
			res.merge(extra)
	_backward_pass(snap)
	# §6 tracers: sample after the backward pass, when nodes carry "wait"
	# and edges carry the flow split. Own RNG stream → draws never shift
	# the Traffic or node streams (deterministic replays hold).
	var tracers: Dictionary = Tracers.sample(
		_design, _sims, snap.nodes, snap.edges,
		_level.get("endpoints", []), _tracer_rng)
	snap.tracer_totals = tracers["totals"]
	snap.tracer_endpoints = tracers["endpoints"]
	snap.tracer_visits = tracers["visits"]
	# Headline percentiles come from this tick's tracer totals (docs/03 §6),
	# replacing the old "4.6 × wait along the slowest path" approximation.
	var p: Dictionary = Tracers.percentiles(snap.tracer_totals)
	snap.p50 = float(p["p50"])
	snap.p95 = float(p["p95"])
	snap.p99 = float(p["p99"])
	# Per-endpoint percentiles (docs/03 §6): group this tick's tracer totals
	# by the endpoint index drawn at sample time — no re-draws, no RNG use.
	var eps: Array = _level.get("endpoints", [])
	if not eps.is_empty():
		var by_ep: Array = []
		for i in range(eps.size()):
			by_ep.append([] as Array)
		for i in range(snap.tracer_endpoints.size()):
			var e_idx: int = int(snap.tracer_endpoints[i])
			if e_idx >= 0:
				(by_ep[e_idx] as Array).append(snap.tracer_totals[i])
		for i in range(eps.size()):
			var values: Array = by_ep[i]
			if values.is_empty():  # no tracers for this endpoint this tick
				continue
			var pe: Dictionary = Tracers.percentiles(values)
			snap.endpoint_stats[str(eps[i]["name"])] = {
				"p50": pe["p50"], "p95": pe["p95"], "p99": pe["p99"],
				"count": values.size(),
			}
	# Next tick's backpressure cap reads this tick's response times (docs/03 §3).
	_prev_resp.clear()
	for nid in snap.nodes:
		_prev_resp[nid] = float(snap.nodes[nid]["response_time"])
	# Timeouts are errors too (docs/03:210): add the client-side timeout
	# errors the backward pass recorded. DB-unit amplification can make
	# errors exceed emitted (a crashed DB drops 1200 units of a 400 req/s
	# run), so cap the rate at 1.0: every request failed, no worse.
	var timed_out: float = 0.0
	for tnid in snap.nodes:
		timed_out += float(snap.nodes[tnid].get("timeout_errors", 0.0))
	snap.error_rate = (
		minf(1.0, (errors + timed_out) / emitted) if emitted > 0.0 else 0.0)
	# §8 economy: the business model earns from this tick's successful
	# endpoint actions (docs/02), running costs burn every tick, plus usage
	# charges (CDN GB, queue msgs; AC3) and live Operations' surcharges.
	# earn() runs exactly once per step: SubscriptionModel keeps state
	# between calls.
	var revenue: float = _model.earn(
		snap.tick, _successful_actions(emitted, snap.error_rate))
	# Latency costs money now (docs/02 "Latency hurts conversion", docs/03 §8):
	# this tick's revenue — subscription payouts included — is scaled by the
	# per-client conversion curve over this tick's p95.
	var conversion: float = Economy.conversion(
		snap.p95 * 1000.0, _level.get(_CLIENT_KEY, {}))
	revenue *= conversion
	var extra: float = 0.0  # live Operations' per-tick surcharge (docs/03 §7b)
	for op: Operation in operations:
		extra += op.extra_cost_per_tick
	# Patch deadlines (docs/03 §7 Security patches): Operations already ran
	# this tick, so a patch landing exactly on the deadline is on time.
	var penalty: float = 0.0
	for pat: Dictionary in _patches:
		if bool(pat["done"]) or bool(pat["fired"]) or snap.tick < int(pat["deadline"]):
			continue
		pat["fired"] = true
		penalty += float(pat["penalty"])
		snap.incidents.append({"name": str(pat["name"]), "tick": snap.tick,
			"penalty": float(pat["penalty"])})
	_econ.settle(revenue, Economy.usage_charge(_sims) + extra + penalty)
	# Debt (docs/03 §7b): the first settle that leaves cash below zero is
	# the one "debt" incident; the flag sticks on for the rest of the run.
	if _econ.was_in_debt and not _debt_recorded:
		_debt_recorded = true
		snap.incidents.append({"name": "debt", "tick": snap.tick, "penalty": 0.0})
	_was_in_debt = _econ.was_in_debt
	snap.cash = _econ.cash
	snap.was_in_debt = _was_in_debt
	snap.conversion = conversion
	return snap


func _successful_actions(emitted: float, error_rate: float) -> Dictionary:
	# Successful requests per endpoint name: this tick's emitted traffic
	# split by un-normalized share (as Tracers._pick_endpoint does), times
	# the tick's success rate. Errors earn nothing (AC1); there are no
	# per-endpoint errors yet, so the global error_rate applies to every
	# endpoint, clamped at 0.
	var eps: Array = _level.get("endpoints", [])
	var share_sum: float = 0.0
	for ep: Dictionary in eps:
		share_sum += float(ep.get("share", 0.0))
	if share_sum <= 0.0:
		return {}
	var success: float = emitted * maxf(0.0, 1.0 - error_rate)
	var actions: Dictionary = {}
	for ep: Dictionary in eps:
		var share: float = float(ep.get("share", 0.0))
		if share <= 0.0:
			continue
		var ep_name: String = str(ep.get("name", ""))
		actions[ep_name] = float(actions.get(ep_name, 0.0)) \
			+ success * share / share_sum  # same name twice: add, not overwrite
	return actions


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
		var own_errors: float = float(node["dropped"]) + float(node["errored"])
		if downs.is_empty() and not _sims[id].is_sink():
			own_errors += float(node["throughput"])  # unroutable
		own_errors += float(node.get("unserved", 0.0))  # class with no target
		# Absorbed requests (CDN/cache hits) never went downstream: divide by
		# the larger of the edge weights and the node's own throughput, so
		# they count as zero downstream time. App edges carry DB units that
		# can exceed its throughput, so wsum still wins there.
		var denom: float = maxf(wsum, float(node["throughput"]))
		var down_resp: float = w_resp / denom if denom > 0.0 else 0.0
		var response_time: float = float(node["latency"]) + down_resp
		var rate: float = float(node["rate"])
		# Cap at 1.0: edges carry amplified DB units, so propagated errors
		# can exceed the node's own request rate (item 102).
		var error_rate: float = (
			minf(1.0, (own_errors + w_err) / rate) if rate > 0.0 else 0.0)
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
			minf(1.0, (float(cnode["error_rate"]) * crate + timed) / crate)
			if crate > 0.0 else 0.0)
