Route App reads to healthy read replicas (shared evenly) while writes
stay on the primary at their 3x cost, per docs/03 §5 "reads only".
ReplicaSim extends DbSim with crash(): capacity 0 like any server pool,
and when every replica is down reads return to the primary so traffic
degrades instead of erroring, mirroring the down cache-aside cache.

- sim/components/replica_sim.gd: ReplicaSim + crash(), registry wired
- app_sim.gd: class-routed _replica_split, primary fallback when all down
- tests: replica routing, crash bypass, all-down fallback, pool parity
