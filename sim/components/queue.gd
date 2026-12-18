class_name QueueSim
extends ComponentSim
## Queue tier (docs/03 §5 line 229, §9 line 335): acks the client in
## ~2 ms, buffers the backlog (shown as "lag"), emits at most its
## capacity downstream, and drops once the finite backlog is full.

const PRICE_PER_M_MSGS := 0.40  # docs/03 §9 cost table: $0.40 per million

var msgs_served: float = 0.0  # last tick's billing meter (AC3)


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.002  # the ack
	monthly_cost = 30.0
	# Rebuild with a finite backlog; the base model queues unbounded.
	model = NodeModel.new(
		int(node.get("count", 1)), _mu(node), float(node.get("max_backlog", 100000.0)))


## AC3: meter messages served per tick for billing, mirroring CdnSim.
func report(metrics: Dictionary) -> Dictionary:
	msgs_served = float(metrics.get("throughput", 0.0))
	return {"msgs_served": msgs_served}


func _mu(node: Dictionary) -> float:
	return 20000.0  # msg/s per instance; size is ignored, like lb


func boot_ticks() -> int:
	return 45  # docs/02:120


func health_ticks() -> int:
	return 0  # joins rotation straight after boot (docs/03:296)


func decouples_callers() -> bool:
	return true  # the ack is the response; what follows is lag, not rt (docs/03 §3)


func forward_classes() -> Array[String]:
	return ["job"]  # the queue emits jobs downstream
