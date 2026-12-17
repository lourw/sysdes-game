class_name AppSim
extends ComponentSim
## Application tier: size table from simulator.gd (mu 300/700/1500,
## base 0.02, cost 50/100/200) plus the App->DB unit amplification
## amp = read_share + 3 * (1 - read_share) (simulator.gd:81-82).


var _amp: float = 1.0


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.02
	monthly_cost = {"S": 50.0, "M": 100.0, "L": 200.0}.get(
		str(node.get("size", "S")), 50.0)
	var share: float = float(level.get("read_share", 1.0))
	_amp = share + 3.0 * (1.0 - share)  # App->DB unit cost


func _mu(node: Dictionary) -> float:
	return {"S": 300.0, "M": 700.0, "L": 1500.0}.get(
		str(node.get("size", "S")), 300.0)


func edge_multiplier(to: ComponentSim) -> float:
	return _amp if to.is_sink() else 1.0


func forward_classes() -> Array[String]:
	# "static" is absent: the App serves it itself if there's no CDN
	# (docs/03:222), so it is absorbed, not routed.
	return ["api", "read", "write", "job"]
