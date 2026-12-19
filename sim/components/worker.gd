class_name WorkerSim
extends ComponentSim
## Worker Pool (docs/03 §5 line 230, §9 line 336): consumes jobs and runs
## each job's `work` (usually DB writes). It's just a node pool: 400 writes/s
## per instance, so a job costing N write units runs at 400/N jobs/s.


var _work: float = 1.0  # write units per job (node `work`, at least 1)


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.0  # docs §9 lists no base latency for workers
	monthly_cost = 40.0
	_work = maxf(1.0, float(node.get("work", 1)))


func _mu(node: Dictionary) -> float:
	# writes/s per instance divided by the job's write cost.
	return 400.0 / maxf(1.0, float(node.get("work", 1)))


func edge_multiplier(to: ComponentSim) -> float:
	# The job's `work` is DB writes and every write costs the DB 3
	# capacity units (docs/03 §9 DB row), like the App's writes.
	return 3.0 * _work if to.is_sink() else 1.0


func boot_ticks() -> int:
	return 45  # docs/02:120


func health_ticks() -> int:
	return 0  # joins rotation straight after boot (docs/03:296)


func forward_classes() -> Array[String]:
	return ["write"]  # the job's work goes to the DB
