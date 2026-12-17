class_name DbSim
extends ComponentSim
## Database tier: simulator.gd's db table (mu 500/1200/3000, base 0.01,
## cost 150/300/600). Sinks complete a request; `replica` reuses this
## script via the registry (same tables today via the fallback).


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.01
	monthly_cost = {"S": 150.0, "M": 300.0, "L": 600.0}.get(
		str(node.get("size", "S")), 300.0)


func _mu(node: Dictionary) -> float:
	return {"S": 500.0, "M": 1200.0, "L": 3000.0}.get(
		str(node.get("size", "S")), 1200.0)


func is_sink() -> bool:
	return true
