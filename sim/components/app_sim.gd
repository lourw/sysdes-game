class_name AppSim
extends ComponentSim
## Application tier: size table from simulator.gd (mu 300/700/1500,
## base 0.02, cost 50/100/200) plus the App->DB unit amplification
## amp = read_share + 3 * (1 - read_share) (simulator.gd:81-82).


var _amp: float = 1.0
var _share: float = 1.0  # read fraction of traffic (level "read_share")


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.02
	monthly_cost = {"S": 50.0, "M": 100.0, "L": 200.0}.get(
		str(node.get("size", "S")), 50.0)
	_share = float(level.get("read_share", 1.0))
	_amp = _share + 3.0 * (1.0 - _share)  # App->DB unit cost


func _mu(node: Dictionary) -> float:
	return {"S": 300.0, "M": 700.0, "L": 1500.0}.get(
		str(node.get("size", "S")), 300.0)


func edge_multiplier(to: ComponentSim) -> float:
	return _amp if to.is_sink() else 1.0


## Cache-aside (docs/03 §3): all reads go to the cache and the App sends
## the miss fraction straight to the backing stores; a down cache is
## bypassed entirely (reads go to the DB, no errors).
## Read replicas (docs/03 §5 "reads only"): reads go to healthy replicas
## and writes (×3 units) stay on the primary; see _replica_split().
func outbound_shares(downs: Array[String], sims: Dictionary, _tick: int) -> Dictionary:
	var cache_id: String = ""
	var backs: Array[String] = []
	for d in downs:
		var down: ComponentSim = sims[d]
		if cache_id == "" and down is CacheSim \
				and (down as CacheSim).pattern == "cache-aside":
			cache_id = d
		else:
			backs.append(d)
	var split: Dictionary = _replica_split(backs, sims, cache_id)
	if not split.is_empty():
		return split
	if cache_id == "" or backs.is_empty():
		return {}
	var cache: CacheSim = sims[cache_id]
	var out: Dictionary = {}
	out[cache_id] = 0.0 if cache.crashed else _share
	var units: float = 3.0 * (1.0 - _share) + _share * cache.miss_fraction()
	for b in backs:
		out[b] = units / backs.size()
	return out


## Read-replica class split (docs/03 §5: replicas serve reads only):
## healthy replicas share read_units evenly, the primary DB(s) take the
## write_units = 3 × (1 - read_share), so the sink total is the amp —
## same as the even split, just class-routed. When every replica has
## crashed the reads return to the primary(s), which take the full amp
## (degrade, never error, like a down cache-aside cache). Shares carry
## the ×3 write cost because edge_multiplier only applies to ABSENT
## downs. Returns {} (today's path) unless replicas are wired, every
## back is a sink (no read-through cache or other relays in the mix)
## and there is either a healthy replica or a non-replica sink to fall
## back to (no fallback: traffic hits the dead replicas and errors stay
## visible).
func _replica_split(backs: Array[String], sims: Dictionary, cache_id: String) -> Dictionary:
	var replicas: Array[String] = []
	var healthy: Array[String] = []
	for b in backs:
		if sims[b] is ReplicaSim:
			replicas.append(b)
			if not (sims[b] as ReplicaSim).crashed:
				healthy.append(b)
		elif not (sims[b] as ComponentSim).is_sink():
			return {}
	if replicas.is_empty():
		return {}
	var primaries: int = backs.size() - replicas.size()
	if healthy.is_empty() and primaries == 0:
		return {}
	var read_units: float = _share
	if cache_id != "":
		read_units *= (sims[cache_id] as CacheSim).miss_fraction()
	var write_units: float = 3.0 * (1.0 - _share)
	var out: Dictionary = {}
	if cache_id != "":
		var cache: CacheSim = sims[cache_id]
		out[cache_id] = 0.0 if cache.crashed else _share
	for b in backs:
		if sims[b] is ReplicaSim:
			out[b] = read_units / float(healthy.size()) \
				if healthy.has(b) else 0.0
		elif healthy.is_empty():
			out[b] = (read_units + write_units) / float(primaries)
		else:
			out[b] = write_units / float(primaries)
	return out


func forward_classes() -> Array[String]:
	# "static" is absent: with no CDN the App absorbs and serves it
	# (docs/03:224); with a CDN it rides the client→cdn→app path, so it
	# never reaches the App as a class to forward.
	return ["api", "read", "write", "job"]
