class_name Operation
extends RefCounted
## Live operation base (docs/03 §7b): started by a player action, advanced
## once per tick; costs money, mutates node state, marks itself done.

var kind: String = ""
var node: String = ""        # target node id
var phase: String = ""
var progress: float = 0.0    # 0..1 (docs/03:285)
var extra_cost_per_tick: float = 0.0
var done: bool = false


func start(_sim: Simulator) -> void:
	## Called once when the action is applied; charge costs here.
	pass


func advance(_sim: Simulator) -> void:
	## Called once per tick while not done. Base does nothing.
	done = true


func boot_remaining(_sim: Simulator) -> int:
	## Ticks until this op's node carries traffic; -1 = never.
	return -1


func extra_load(_sim: Simulator) -> Dictionary:
	## Node id -> req/s injected into that node's incoming while this op
	## runs (docs/03 §7b). Internal load, not counted as emitted traffic.
	return {}


func on_cancelled(_sim: Simulator) -> void:
	## Called if the target node vanishes; un-bill anything charged here.
	pass
