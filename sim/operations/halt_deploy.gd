class_name HaltDeploy
extends Operation
## Player halt of a live canary deploy (docs/03:300): a one-tick
## Operation that restores the old μ the same tick. No live canary on
## the node: log-only no-op.


func _init(node_id: String) -> void:
	kind = "halt_deploy"
	node = node_id


func start(sim: Simulator) -> void:
	for op: Operation in sim.operations:
		if op.node == node and op is CanaryDeploy:
			var canary: CanaryDeploy = op
			canary.halt(sim)
	done = true
