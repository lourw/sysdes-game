class_name AppSim
extends ComponentSim
## Application tier: size table from simulator.gd (mu 300/700/1500,
## base 0.02, cost 50/100/200) plus the App->DB unit amplification
## amp = read_share + 3 * (1 - read_share) (simulator.gd:81-82), which
## only rides the {} (not class-routed) path in edge_multiplier().


var _amp: float = 1.0
var _mix: Dictionary = {}  # per-request read/write/job work (RequestMix)
var _level: Dictionary = {}  # kept for unserved_fraction's needing()


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.02
	_level = level
	monthly_cost = {"S": 50.0, "M": 100.0, "L": 200.0}.get(
		str(node.get("size", "S")), 50.0)
	var read_share: float = float(level.get("read_share", 1.0))
	_amp = read_share + 3.0 * (1.0 - read_share)  # App->DB unit cost
	_mix = RequestMix.per_request(level)


func _mu(node: Dictionary) -> float:
	return {"S": 300.0, "M": 700.0, "L": 1500.0}.get(
		str(node.get("size", "S")), 300.0)


func edge_multiplier(to: ComponentSim) -> float:
	return _amp if to.is_sink() else 1.0


func edge_static_fraction(_to: ComponentSim) -> float:
	return 0.0  # an App's downstreams do api work; static never leaves it


## Class split (docs/03 §3 "Routing rules"): every class goes only to
## the components that take it, at the work per request the level's
## endpoints define (RequestMix: without endpoints that is exactly the
## legacy read_share split, so those levels keep today's numbers).
## Reads (1 unit each): with a cache-aside cache the cache takes all
## reads and its miss fraction goes straight on to the stores (a
## crashed cache is cold, miss 1.0, so the stores carry the reads:
## bypass, no errors). Store reads go evenly to healthy replicas, else
## to the DBs, else to the crashed replicas so the errors stay visible
## (docs/03 §5 "reads only"). Writes (3 units each) go to the DBs;
## jobs go evenly to queues, else evenly to workers. Every wired edge
## gets an entry (0.0 if unused).
## Returns {} — today's even split through edge_multiplier — when any
## downstream is not a cache, replica, db, queue or worker, including a
## read-through cache: that cache relays the whole request flow and
## forwards its own misses (docs/03 §3 line 112), so its numbers stay
## the relay's.
func outbound_shares(downs: Array[String], sims: Dictionary, _tick: int) -> Dictionary:
	var cache_id: String = ""
	var replicas: Array[String] = []
	var dbs: Array[String] = []
	var queues: Array[String] = []
	var workers: Array[String] = []
	for d in downs:
		var down: ComponentSim = sims[d]
		if down is CacheSim:
			if (down as CacheSim).pattern != "cache-aside":
				return {}  # read-through relay: the legacy path
			if cache_id == "":
				cache_id = d  # a second cache-aside cache stays idle
		elif down is ReplicaSim:
			replicas.append(d)
		elif down is DbSim:
			dbs.append(d)
		elif down is QueueSim:
			queues.append(d)
		elif down is WorkerSim:
			workers.append(d)
		else:
			return {}  # some other relay (lb, cdn, ...): even split
	var out: Dictionary = {}
	for d in downs:
		out[d] = 0.0
	# Static requests that reach the App are served here: they use its
	# capacity but cause no reads, writes or jobs (item 106 AC2), so
	# every class share is scaled to the api fraction of the traffic.
	var api: float = 1.0 - static_fraction
	# Reads: the cache first; what the cache does not absorb (or all of
	# it, with no cache) continues on to the stores.
	var store_reads: float = float(_mix["read"]) * api
	if cache_id != "":
		var cache: CacheSim = sims[cache_id]
		out[cache_id] = 0.0 if cache.crashed else store_reads
		store_reads *= cache.miss_fraction()  # 1.0 while crashed
	# Store reads: healthy replicas, else DBs, else the crashed ones.
	var targets: Array[String] = []
	for r in replicas:
		if not (sims[r] as ReplicaSim).crashed:
			targets.append(r)
	if targets.is_empty() and not dbs.is_empty():
		targets = dbs
	if targets.is_empty():
		targets = replicas
	for t in targets:
		out[t] += store_reads / float(targets.size())
	# Writes: 3 units each, to the DBs.
	for d in dbs:
		out[d] += 3.0 * float(_mix["write"]) * api / float(dbs.size())
	# Jobs: evenly to queues, else evenly to workers.
	var job_targets: Array[String] = queues if not queues.is_empty() else workers
	for t in job_targets:
		out[t] += float(_mix["job"]) * api / float(job_targets.size())
	return out


## Fraction of this App's requests whose class has no accepting
## downstream (docs/03 §3 line 119): reads need a cache-aside cache,
## replica or DB, writes a DB, jobs a queue or worker. What is missing
## becomes errors (Simulator.step). Returns 0.0 when the App uses its
## {} even split — a read-through cache or other relay owns the flow
## there, and its own drop rules apply.
func unserved_fraction(downs: Array[String], sims: Dictionary) -> float:
	var read_target: bool = false
	var write_target: bool = false
	var job_target: bool = false
	for d in downs:
		var down: ComponentSim = sims[d]
		if down is CacheSim:
			if (down as CacheSim).pattern != "cache-aside":
				return 0.0  # read-through relay: the legacy path
			read_target = true
		elif down is ReplicaSim:
			read_target = true
		elif down is DbSim:
			read_target = true
			write_target = true
		elif down is QueueSim or down is WorkerSim:
			job_target = true
		else:
			return 0.0  # some other relay (lb, cdn, ...): even split
	var missing: Array[String] = []
	if not read_target:
		missing.append("read")
	if not write_target:
		missing.append("write")
	if not job_target:
		missing.append("job")
	if missing.is_empty():
		return 0.0
	# Static requests are served here, so they never lack a downstream
	# for their work (item 106 AC2): only the api fraction can be unserved.
	return RequestMix.needing(_level, missing) * (1.0 - static_fraction)


func forward_classes() -> Array[String]:
	# "static" is absent: with no CDN the App absorbs and serves it
	# (docs/03:224); with a CDN it rides the client→cdn→app path, so it
	# never reaches the App as a class to forward.
	return ["api", "read", "write", "job"]
