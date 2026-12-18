class_name Snapshot
extends RefCounted

## One recorded tick of a run: per-node metrics, per-edge rates and the
## headline numbers the UI and win checks read.

var tick: int = 0
var nodes: Dictionary = {}  # id -> NodeModel.step() dict plus "healthy",
                           # "response_time" and "error_rate" (backward pass)
var edges: Dictionary = {}  # "from>to" -> req/s on the edge this tick
var p50: float = 0.0        # seconds, percentile of the tick's tracer totals
var p95: float = 0.0        # seconds, percentile of the tick's tracer totals
var p99: float = 0.0        # seconds, percentile of the tick's tracer totals
var error_rate: float = 0.0
var cash: float = 0.0
var conversion: float = 1.0  # revenue multiplier this tick (docs/03 §8)
var incidents: Array = []  # patch-deadline incidents fired this tick (docs/03 §7)
var was_in_debt: bool = false  # run has EVER been in debt (docs/03 §7b, caps stars)
# Raw per-tick tracer samples (docs/03 §6), read by the percentile layer and
# the dot renderer; not part of to_dict() — win checks don't need them.
var tracer_totals: Array = []  # 200 trip times in seconds
var tracer_endpoints: Array = []  # per-tracer endpoint index, -1 untagged
var tracer_visits: Dictionary = {}  # id -> how many tracers entered the node
# Endpoint name -> {"p50", "p95", "p99", "count"} for this tick (seconds),
# from the tracer totals grouped by each tracer's drawn endpoint.
var endpoint_stats: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"tick": tick,
		"nodes": nodes,
		"edges": edges,
		"p50": p50,
		"p95": p95,
		"p99": p99,
		"error_rate": error_rate,
		"cash": cash,
		"conversion": conversion,
		"incidents": incidents,
		"was_in_debt": was_in_debt,
		"endpoint_stats": endpoint_stats,
	}
