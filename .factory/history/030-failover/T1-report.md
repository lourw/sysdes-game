Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/db_sim.gd`: in `_init`, after the size-table line, double `monthly_cost` when `node["type"] == "db"` and `bool(node.get("standby", false))`. Type guard keeps `ReplicaSim` (a subclass) unaffected.
- `docs/02-core-loop.md`: added one bullet under `### Failover` stating the flag is the node's `standby` boolean and doubles the DB Primary's monthly cost.
- `tests/sim/test_db_standby.gd` (+ generated `.uid`): new test.

## Tests
- `test_standby_doubles_db_cost` in `tests/sim/test_db_standby.gd`: proves AC3 — hand-computed burn (plain 400/600 per tick, standby 700/600, per-tick difference exactly 0.5), standby leaves `model.mu` at 1200.0 (no capacity added) and snapshot `rho` identical to the plain run (serves no traffic), and a missing flag costs the same as explicit `standby: false`. Test was written first and failed on the cost asserts before the sim change.

## Follow-ups
- Packet deviation: `s.nodes["db"]["mu"]` does not exist in snapshot node dicts (NodeModel.step returns rate/rho/backlog/wait/latency/dropped/throughput). Used the repo's established pattern `sim._sims["db"].model.mu` (as in test_components.gd / test_worker.gd) for the mu assertion; rho equality covers the snapshot side. Packets should check snapshot key names.
- No config keys, no UI, no snapshot field added (per packet); failover behavior deferred to T2/T3.
