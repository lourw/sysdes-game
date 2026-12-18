class_name DbSim
extends ComponentSim
## Database tier: simulator.gd's db table (mu 500/1200/3000, base 0.01,
## cost 150/300/600). Sinks complete a request; `replica` has its own
## ReplicaSim subclass of this one (same tables, crash inherited).


func _init(node: Dictionary, level: Dictionary) -> void:
	super(node, level)
	base_latency = 0.01
	monthly_cost = {"S": 150.0, "M": 300.0, "L": 600.0}.get(
		str(node.get("size", "S")), 300.0)
	# Standby (docs/02 §Failover): a hot spare costs about one extra DB
	# per month and serves no traffic. The type guard is required:
	# ReplicaSim extends DbSim and replicas never carry a standby.
	if str(node.get("type", "")) == "db" and bool(node.get("standby", false)):
		monthly_cost *= 2.0


## Crash state (docs/03 §7, docs/02 §Failover): the base `crashed` flag
## and crash()/revive() serve dbs and replicas — capacity 0 comes from
## the simulator, never from editing the pool; the flag makes revive()
## safe, so the failover promotion and the crash_ended edge cannot
## double-restore.


func _mu(node: Dictionary) -> float:
	return {"S": 500.0, "M": 1200.0, "L": 3000.0}.get(
		str(node.get("size", "S")), 1200.0)


func is_sink() -> bool:
	return true


func is_primary() -> bool:
	## A DB Primary with a standby also starts the failover operation in
	## simulator.gd; the ReplicaSim subclass answers false
	## (docs/02 §Failover).
	return true
