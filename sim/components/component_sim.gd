class_name ComponentSim
extends RefCounted
## Shared contract, docs/03 §"How components interact", scalar subset:
## one aggregated req/s rate, no request classes yet. The simulator loop
## calls only these methods, never a type string.

var model: NodeModel  # queueing math for this node
var base_latency: float = 0.01  # s, added to wait to report "latency"
var monthly_cost: float = 0.0  # $/month per instance
var crashed: bool = false  # crash flag (docs/03 §7): the ONE record of a
# crash. Simulator.step turns it into zero capacity; nothing edits
# `servers` for a crash, so Operations own the pool alone.
var static_fraction: float = 0.0  # share of this node's incoming traffic
# that is static work (item 106). Sources set it from the level in _init;
# Simulator.step's forward loop fills every other node's from the edges.
var _max_conc: int = 0  # node prop max_concurrency; 0 = unlimited (docs/03 §3)


func _init(node: Dictionary, _level: Dictionary) -> void:
	model = NodeModel.new(int(node.get("count", 1)), _mu(node))
	_max_conc = int(node.get("max_concurrency", 0))


func _mu(node: Dictionary) -> float:
	# fallback = simulator.gd's db-like table for unknown types
	return {"S": 500.0, "M": 1200.0, "L": 3000.0}.get(
		str(node.get("size", "S")), 1200.0)


func is_source() -> bool:
	return false  # clients emit traffic


func is_sink() -> bool:
	return false  # sinks complete a request


func decouples_callers() -> bool:
	return false  # nodes behind this one add to a caller's response time


func forward_classes() -> Array[String]:
	return []  # sinks forward nothing


func source_rate(_tick: int, _traffic: Traffic) -> float:
	return 0.0


func max_concurrency() -> int:
	return _max_conc  # in-flight requests all instances can hold; 0 = unlimited


func edge_multiplier(_to: ComponentSim) -> float:
	return 1.0  # App overrides to carry DB units


func edge_static_fraction(_to: ComponentSim) -> float:
	return static_fraction  # every outgoing edge carries the node's share


func warm(_in_rate: float) -> void:
	pass  # only caches care (docs/03 §Cache row)


func boot_ticks() -> int:
	return 60  # provisioning time (docs/02:116); cache/queue/worker override


func health_ticks() -> int:
	return 5  # LB detection delay (docs/03:296); 0 = joins right after boot


func on_server_joined() -> void:
	pass  # called by Simulator.add_server after the pool grew


func crash() -> void:
	## Crash (docs/03 §7): flag only — the simulator zeroes capacity from
	## the flag; CacheSim overrides to also reset warmth.
	crashed = true


func revive() -> void:
	## Crash window over: safe revive, a no-op on a healthy node, so the
	## failover promotion and the crash_ended edge cannot double-restore.
	if crashed:
		crashed = false


func report(_metrics: Dictionary) -> Dictionary:
	return {}  # per-tick extras merged into the snapshot's node dict;
	# _metrics is this tick's model.step() result; only metered components override


func outbound_shares(_downs: Array[String], _sims: Dictionary, _tick: int) -> Dictionary:
	return {}  # {} = default even split; App overrides for cache-aside


func unserved_fraction(_downs: Array[String], _sims: Dictionary) -> float:
	return 0.0  # only the App routes per class (docs/03 §3); relays
	# forward everything they receive, so nothing goes unserved here
