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
func outbound_shares(downs: Array[String], sims: Dictionary) -> Dictionary:
	var cache_id: String = ""
	var backs: Array[String] = []
	for d in downs:
		var down: ComponentSim = sims[d]
		if cache_id == "" and down is CacheSim \
				and (down as CacheSim).pattern == "cache-aside":
			cache_id = d
		else:
			backs.append(d)
	if cache_id == "" or backs.is_empty():
		return {}
	var cache: CacheSim = sims[cache_id]
	var out: Dictionary = {}
	out[cache_id] = 0.0 if cache.crashed else _share
	var units: float = 3.0 * (1.0 - _share) + _share * cache.miss_fraction()
	for b in backs:
		out[b] = units / backs.size()
	return out


func forward_classes() -> Array[String]:
	# "static" is absent: the App serves it itself if there's no CDN
	# (docs/03:222), so it is absorbed, not routed.
	return ["api", "read", "write", "job"]
