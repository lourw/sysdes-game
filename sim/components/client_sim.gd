class_name ClientSim
extends ComponentSim
## Traffic source: infinite capacity, free, emits the level's curve
## (simulator.gd: client mu INF / base 0 / cost 0).


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.0
	monthly_cost = 0.0


func _mu(_node: Dictionary) -> float:
	return INF  # the source is never the bottleneck


func is_source() -> bool:
	return true


func source_rate(tick: int, traffic: Traffic) -> float:
	return traffic.rate_at(tick)
