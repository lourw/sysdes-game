Verdict: PASS

## AC check
- AC3: ✅ `test_standby_doubles_db_cost` proves both halves. Cost: hand-computed burn verified independently — app M is 100/mo (`sim/components/app_sim.gd:15`), db M is 300/mo (`sim/components/db_sim.gd:11-12`), burn is `-monthly/ticks_per_month` per tick (`sim/simulator.gd:265-266`), so plain 400/600 vs standby 700/600 per tick is right; removing or altering the doubling fails both cash assertions and the exact 0.5 per-tick difference. Serves-no-traffic: `mu == 1200.0` (db M capacity unchanged, `sim/components/db_sim.gd:21`) fails if standby adds capacity; equal `rho` between runs (`sim/node_model.gd:62` puts rho in the snapshot) fails if standby diverts or takes traffic. Explicit `standby: false` vs missing-key equality catches a `has()`-instead-of-truthiness implementation.

## Findings (FAIL only if at least one is blocking)
- None blocking. Verified: type guard is load-bearing and correct — `ReplicaSim extends DbSim` with no `_init` override (`sim/components/replica_sim.gd:2`), and `Design.add_node` sets `type` on the node dict (`sim/design.gd:13`) which is what `ComponentRegistry.create` receives (`sim/simulator.gd:35`). Doc bullet appended in the same commit at the requested spot. Diff is exactly 4 files / 61 insertions, in packet budget; `.uid` committed; no config/UI/snapshot additions; sim stays pure, no new RNG use. Focused test passes; `factory gate --item 30 --task 1` passes (lint + test).
- [nit] `tests/sim/test_db_standby.gd:41`: the mu check reads the private `standby._sims["db"].model.mu`; the packet suggested `s.nodes["db"]["mu"]`, but the snapshot dict has no `mu` key (`sim/node_model.gd:60-68`), so the builder's access is the only way to prove it — noted only because it couples the test to Simulator internals.

Run log: .factory/logs/ (focused + gate both PASS).
