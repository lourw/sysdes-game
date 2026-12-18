class_name ReplicaSim
extends DbSim
## Read replica: same numbers as the DB (docs/03 §9 "Read Replica | same
## as DB size"); §5 Read Replica row says same as DB, reads only — the
## read-only restriction is already enforced by `Router.ACCEPTS`, so this
## class adds no table overrides; extending DbSim is the point.
## Crash (docs/03 §7): capacity 0 like any server pool, so inbound reads
## become drops via NodeModel.step's capacity-0 branch — DbSim's crash()
## and `crashed` flag serve replicas too (app_sim routes around them).


func is_primary() -> bool:
	## Replicas take no failover crash edges (docs/02 §Failover): their
	## crash events act through capacity_scale only, as before.
	return false
