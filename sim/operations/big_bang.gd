class_name BigBangDeploy
extends Operation
## Big-bang deploy (docs/02:127): every instance switches to the release
## in one tick — no capacity dip, no extra cost; a bad release would hit
## 100% of traffic (docs/03:301). Done at start(), like RemoveOperation.

var _release: Release


func _init(node_id: String, release: Release) -> void:
	kind = "deploy"
	node = node_id
	phase = "in_rotation"
	_release = release


func start(sim: Simulator) -> void:
	sim.apply_release(node, _release)
	progress = 1.0
	done = true
