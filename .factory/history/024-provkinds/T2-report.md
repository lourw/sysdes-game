Status: done
Gate: PASS (lint, test)
## Changed
- `sim/operations/operation.gd`: added virtual `extra_load(_sim) -> Dictionary` (node id -> req/s injected into incoming while the op runs; docs/03 §7b), base returns `{}`.
- `sim/operations/replica_sync_operation.gd` (new, + `.uid`): `ReplicaSyncOperation extends Operation`; SYNC_TICKS 120 (docs/02:118), SYNC_SHARE 0.2 (docs/03:297). `syncing` phase only (no health check), charges at order time / refunds on cancel like ProvisionOperation, joins the pool via `sim.add_server` at `_done_at`, and `extra_load` returns flat `0.2 * servers * mu * capacity_scale` on the primary while syncing.
- `sim/simulator.gd`: `_find_primary()` (first `DbSim` with `is_primary()` true, `""` if none); `_make_operation`'s `add_app` branch returns `ReplicaSyncOperation.new(id, _find_primary())` for `ReplicaSim` nodes; `step()` merges each live op's `extra_load` into `incoming` after the source loop, deliberately not into `emitted` (internal replication traffic).
- `docs/03-simulation-model.md`: §7b "New read replica" row now states the 120 s sync and `+20% of the primary's capacity (servers x mu)`.
## Tests
- `test_replica_server_syncs_for_120_ticks` in `tests/sim/test_replica_sync.gd`: op is `provision`/`syncing` with booting [120] at tick 0; pool stays 1 and replica rho stays 180/1200 through tick 119; at tick 120 the op exits and servers == 2; tick 121 replica rho is 180/2400 (accepts reads only when done). Proves AC2's accept-reads-when-done half.
- `test_sync_loads_primary` in `tests/sim/test_replica_sync.gd`: db rho baseline 60/1200, exactly 300/1200 (= 60 + 0.2*1200) at ticks 5 and 115 while syncing, back to 60/1200 at tick 121. Proves AC2's extra-primary-load half.
## Follow-ups
- Primary choice is "first `is_primary()` wins" per the packet; multi-primary / explicit primary selection is out of scope (052 territory).
- Sync load is flat, not scaled by progress, and does not appear in `emitted` or edge-rate totals — both per the DECIDED note in the packet.
