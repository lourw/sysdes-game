Per-type provisioning makes the operation table in docs/03 §7b real:
caches boot in 30 s and join cold (pool warmth spreads x (n-1)/n),
queues and workers boot in 45 s with no LB health check, and a new
read replica now goes through a 120 s `syncing` phase that loads the
primary with 20% of its capacity and only joins the replica's pool
when the copy completes. Times come from ComponentSim virtuals, so
new component types set their own without touching the operations.
