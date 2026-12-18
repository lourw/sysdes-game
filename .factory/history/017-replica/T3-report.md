Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/app_sim.gd`: `_replica_split` now handles the zero-healthy case — when every wired replica has crashed and at least one non-replica sink back exists, crashed replicas get `0.0` and each primary splits `read_units + write_units` (with one DB at read_share 0.9 that is exactly the amp, 1.2 × throughput). The cache-aside cache entry and the healthy-replica path are unchanged; with no non-replica sink the guard still returns `{}` so the old path keeps errors visible. Doc comment updated.
- `tests/sim/test_replica.gd`: added `test_reads_return_to_primary_when_all_replicas_down` and `test_replica_saturates_like_any_pool`.
## Tests
- `test_reads_return_to_primary_when_all_replicas_down` in `tests/sim/test_replica.gd`: proves AC2 fallback — both replicas 0.0, db edge 240.0 (200 × (0.9 + 3 × 0.1)), error_rate 0.0 (degrade, never error). Failed before the change (80.0 to each dead replica, 0.8 error rate), passes after.
- `test_replica_saturates_like_any_pool` in `tests/sim/test_replica.gd`: hand-computed pool math on an S replica (c=1, mu=500) at 600 in: rho 1.2, backlog 100→200, wait 0.2→0.4, throughput 500, dropped 0; identical rho/backlog/wait/throughput to a fresh `DbSim` S at the same load — same tables, same pool math. Passed without sim changes, confirming saturation needs no code.
- Full gate (`factory gate --item 17 --task 3`): lint + all tests green; T2 tests and `test_backward_pass.gd` untouched and still passing (healthy path unchanged).
## Follow-ups
- None. Out-of-scope items (recovery, level-driven crashes, replica-only-no-DB topology) left as the packet dictates.
