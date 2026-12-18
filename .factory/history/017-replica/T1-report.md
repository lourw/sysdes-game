Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/replica_sim.gd` (new, + generated `.uid`): `ReplicaSim extends DbSim` — no table overrides (docs/03 §9 same as DB; §5 read-only enforced by `Router.ACCEPTS`), plus `crashed` flag and `crash()` that sets `model.servers = 0` like the CacheSim crash pattern.
- `sim/components/registry.gd`: `"replica"` now preloads `replica_sim.gd`; dropped the "same tables today" comment.
- `sim/components/db_sim.gd`: doc comment updated — replica has its own `ReplicaSim` subclass instead of reusing this script.
- `tests/sim/test_components.gd`: extended replica block + new crash test.
## Tests
- `test_db_component_via_registry` in `tests/sim/test_components.gd`: registry-built `"replica"` is now a `ReplicaSim`, still a sink with the DB S table (mu 500).
- `test_replica_crash_zeroes_capacity` in `tests/sim/test_components.gd`: healthy replica drops 0 of 100 req/s; after `crash()`, `step(100.0)` returns `dropped == 100.0` and `throughput == 0.0` (NodeModel capacity-0 branch) and `crashed == true`.
## Follow-ups
- Reads returning to the primary when all replicas are down, and replica saturation behavior end-to-end, are T3 per the packet; the `is ReplicaSim` assertion here is the registry-side half of AC2.
- Packet said to commit the generated `.uid` with the script; it is present in the worktree (untracked) for the scheduler's commit.
