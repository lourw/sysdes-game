Verdict: PASS

## AC check
- AC3: ✅ `test_worker_writes_cost_three_units` (tests/sim/test_worker.gd:41) builds client→queue→worker→db L at 100 req/s and asserts `w>db` = 300 with work 1 (100×1×3) and 600 with work 2 (100×2×3). Hand-computed and correct: DB L is 3000 units/s (docs/03:357) so neither load saturates it, worker mu (400/work) clears 100 jobs/s, and worker's base `outbound_shares` returns {} so the simulator applies `edge_multiplier` (sim/simulator.gd:517-521). Not tautological: reverting the override leaves the edge at 100/200 and both asserts fail; breaking the `work` parse fails only the second.
- Packet fidelity: `work` stored with `maxf(1.0, ...)` floor (worker.gd:15); `edge_multiplier` is `3.0 * _work if to.is_sink() else 1.0` (worker.gd:26), mirroring AppSim's pattern (app_sim.gd:28-29). No other test asserts a worker→DB edge value (checked test_endpoints.gd, test_tracers.gd, test_economy.gd — none assert w>db or the DB's worker-borne load), so nothing needed updating. Docs already state writes cost 3 units (docs/03:226, :357), so no doc change required.
- Gate: `factory test tests/sim/test_worker.gd` PASS; `factory gate --item 104 --task 3` PASS (lint + test).
- Constraints: diff is ~10 sim lines + 32 test lines, sim/ stays pure, static types used.

## Findings
- [nit] `sim/components/worker.gd:15,21`: the `maxf(1.0, float(node.get("work", 1)))` expression is duplicated in `_init` and `_mu`; `_mu` could use `_work` (or a shared parse) so the floor rule lives in one place.
