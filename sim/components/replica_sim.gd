class_name ReplicaSim
extends DbSim
## Read replica: same numbers as the DB (docs/03 §9 "Read Replica | same
## as DB size"); §5 Read Replica row says same as DB, reads only — the
## read-only restriction is already enforced by `Router.ACCEPTS`, so this
## class adds no table overrides; extending DbSim is the point.
## Crash (docs/03 §7): replicas take the same crash edges as every other
## component — the generic crash()/revive() path in simulator.gd sets the
## base `crashed` flag. App's outbound_shares then routes reads around
## a crashed replica (inbound 0, no drops); the capacity-0 branch is
## the backstop for traffic that still arrives.


func is_primary() -> bool:
	## Replicas never start a failover (docs/02 §Failover): only a DB
	## Primary with a standby does. Crash edges still reach replicas
	## through the generic path in simulator.gd.
	return false
