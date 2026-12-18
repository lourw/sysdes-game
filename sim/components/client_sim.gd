class_name ClientSim
extends ComponentSim
## Traffic source: infinite capacity, free, emits the level's curve
## (simulator.gd: client mu INF / base 0 / cost 0).


var timeout: float = 2.0  # s; slower requests count as errors (docs/03:210)


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.0
	monthly_cost = 0.0
	timeout = float(level.get("timeout", 2.0))


func _mu(_node: Dictionary) -> float:
	return INF  # the source is never the bottleneck


func is_source() -> bool:
	return true


func forward_classes() -> Array[String]:
	return ["api"]  # class fan-out happens at the App (endpoints.gd:4-7)


func source_rate(tick: int, traffic: Traffic) -> float:
	return traffic.rate_at(tick)
