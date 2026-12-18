class_name CdnSim
extends ComponentSim
## CDN edge tier (docs/03 §5 CDN row, §9): a fixed ~95% of static requests
## return at the edge with ~10 ms; the 5% misses are forwarded to the
## origin (its downstream App, docs/03 §3 rule 5). mu effectively
## unlimited; billing is per GB (later task), so monthly cost is 0.


const PRICE_PER_GB := 0.08  # docs/03 §9 cost table; charging is later economy work

var _hit: float  # fixed edge hit rate (docs/03 §9: no warmth ramp)
var avg_kb: float  # average asset size served at the edge (docs/03 §9 note)
var gb_served: float = 0.0  # last tick's billing meter (AC3)


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.01
	monthly_cost = 0.0  # billed per GB, later task
	_hit = float(node.get("config", {}).get("hit_rate", 0.95))
	avg_kb = float(node.get("config", {}).get("avg_kb", 80.0))


func _mu(_node: Dictionary) -> float:
	return INF  # effectively unlimited (docs/03 §9)


func hit_rate() -> float:
	return _hit


func miss_fraction() -> float:
	return 1.0 - _hit


## AC3: meter GB served per tick for billing (docs/03 §5 CDN row). 95% of
## static is served at the edge, so bill edge hits × avg asset size;
## decimal GB (1 GB = 1e6 KB). Reports only, charging is later economy work.
func report(metrics: Dictionary) -> Dictionary:
	gb_served = float(metrics.get("throughput", 0.0)) * hit_rate() * avg_kb / 1000000.0
	return {"gb_served": gb_served}


## Relay, not a sink: misses go on to the origin.
func is_sink() -> bool:
	return false


func forward_classes() -> Array[String]:
	return ["static"]


## Each downstream gets miss_fraction(); the 95% hits are absorbed
## because the shares sum below 1.0 (same shape as read-through caches).
func outbound_shares(downs: Array[String], _sims: Dictionary, _tick: int) -> Dictionary:
	if downs.is_empty():
		return {}
	var out: Dictionary = {}
	var share: float = miss_fraction() / downs.size()
	for d in downs:
		out[d] = share
	return out
