class_name RemoveOperation
extends Operation
## Removes a node from the live design (docs/03 §7b "Remove node") at
## action-apply time, so this tick's graph and costs exclude it. The
## Operation exists to log it; it is done immediately.


func _init(node_id: String) -> void:
	kind = "remove"
	node = node_id
	phase = "removing"


func start(sim: Simulator) -> void:
	sim.remove_node_now(node)
	phase = "done"
	progress = 1.0
	done = true
