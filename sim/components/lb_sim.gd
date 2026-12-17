class_name LbSim
extends ComponentSim
## Load balancer: flat 50000 req/s capacity for every size
## (simulator.gd: lb mu 50000 / base 0.001 / cost 20).


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.001
	monthly_cost = 20.0


func _mu(_node: Dictionary) -> float:
	return 50000.0  # size is ignored


func forward_classes() -> Array[String]:
	return Router.CLASSES  # an LB forwards whatever it receives
