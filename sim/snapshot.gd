class_name Snapshot
extends RefCounted

## One recorded tick of a run: per-node metrics, per-edge rates and the
## headline numbers the UI and win checks read.

var tick: int = 0
var nodes: Dictionary = {}  # id -> NodeModel.step() dict plus "healthy",
                           # "response_time" and "error_rate" (backward pass)
var edges: Dictionary = {}  # "from>to" -> req/s on the edge this tick
var p99: float = 0.0        # seconds, slowest client path
var error_rate: float = 0.0
var cash: float = 0.0


func to_dict() -> Dictionary:
	return {
		"tick": tick,
		"nodes": nodes,
		"edges": edges,
		"p99": p99,
		"error_rate": error_rate,
		"cash": cash,
	}
