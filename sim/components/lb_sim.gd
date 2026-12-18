class_name LbSim
extends ComponentSim
## Load balancer: flat 50000 req/s capacity for every size
## (simulator.gd: lb mu 50000 / base 0.001 / cost 20).


const HEALTH_CHECK_DELAY := 5  # seconds a failure must persist before removal, docs/03:223

var _failed_at: Dictionary = {}  # downstream id -> first tick seen dead


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.001
	monthly_cost = 20.0


## Health checks (docs/03:223): keep sending to a dead downstream (crash
## capacity_scale 0) for HEALTH_CHECK_DELAY ticks, then route around it
## until it is healthy again. {} = default even split.
func outbound_shares(downs: Array[String], sims: Dictionary, tick: int) -> Dictionary:
	var healthy: Array[String] = []
	var skipped: Array[String] = []
	for d in downs:
		var down: ComponentSim = sims[d]
		if down.model.capacity_scale <= 0.0:
			if not _failed_at.has(d):
				_failed_at[d] = tick
			if tick - int(_failed_at[d]) >= HEALTH_CHECK_DELAY:
				skipped.append(d)
			else:
				healthy.append(d)  # detection delay not elapsed: keep sending
		else:
			_failed_at.erase(d)
			healthy.append(d)
	if skipped.is_empty():
		return {}  # nothing removed yet: even split, unchanged
	if healthy.is_empty():
		return {}  # nowhere healthy: errors keep flowing
	var out: Dictionary = {}
	for d in healthy:
		out[d] = 1.0 / healthy.size()
	for d in skipped:
		out[d] = 0.0
	return out


func _mu(_node: Dictionary) -> float:
	return 50000.0  # size is ignored


func forward_classes() -> Array[String]:
	return Router.CLASSES  # an LB forwards whatever it receives
