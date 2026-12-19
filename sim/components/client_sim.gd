class_name ClientSim
extends ComponentSim
## Traffic source: infinite capacity, free, emits the level's curve
## (simulator.gd: client mu INF / base 0 / cost 0).


var timeout: float = 2.0  # s; slower requests count as errors (docs/03:210)
var _split_static: bool = false  # set by outbound_shares each tick: this
# tick's split sent static to CDNs and everything else past them, so
# edge_static_fraction knows the edge classes below apply (docs/03 §3 r5).


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.0
	monthly_cost = 0.0
	timeout = float(level.get("timeout", 2.0))
	static_fraction = RequestMix.static_share(level)  # item 106


func _mu(_node: Dictionary) -> float:
	return INF  # the source is never the bottleneck


func is_source() -> bool:
	return true


func forward_classes() -> Array[String]:
	return ["api"]  # class fan-out happens at the App (endpoints.gd:4-7)


func source_rate(tick: int, traffic: Traffic) -> float:
	return traffic.rate_at(tick)


## Rule 5 (docs/03 §3): static goes to the CDN edge, everything else
## past it. With at least one CDN and one other downstream the CDNs
## share `static_fraction` evenly and the others share the rest evenly
## (0.0 to the CDNs when the level has no static work). Otherwise {} —
## the default even split, which the CDN-only wiring relies on.
func outbound_shares(downs: Array[String], sims: Dictionary, _tick: int) -> Dictionary:
	var cdns: Array[String] = []
	var rest: Array[String] = []
	for d in downs:
		if sims[d] is CdnSim:
			cdns.append(d)
		else:
			rest.append(d)
	_split_static = not cdns.is_empty() and not rest.is_empty()
	if not _split_static:
		return {}
	var out: Dictionary = {}
	for d in cdns:
		out[d] = static_fraction / float(cdns.size())
	for d in rest:
		out[d] = (1.0 - static_fraction) / float(rest.size())
	return out


## When that split applied the CDN edges carry only static work and the
## others none of it; otherwise the node's own share (base).
func edge_static_fraction(to: ComponentSim) -> float:
	if not _split_static:
		return static_fraction
	return 1.0 if to is CdnSim else 0.0
