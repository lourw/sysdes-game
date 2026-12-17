Verdict: PASS

## AC check
- AC3 (forwards misses): ✅ test_read_through_forwards_misses — tick 1 cold forwards 240 on cache>db, tick 2 warmth 1.0 absorbs hits (210); fails if forwarding or share math breaks.
- AC3 (crashed cache fails reads): ✅ test_read_through_crash_fails_reads — after crash: cache>db == 0.0, global error_rate == 1.0, nodes["cache"]["error_rate"] == 1.0, warmth reset, warm() no-op. Non-tautological: without `model.servers = 0` tick 2 (cold after reset) forwards 240 and errors 0, so every new assertion fails. Mechanism verified against node_model.gd:22-31 (capacity 0 → dropped = rate) and simulator.gd:104,129 (dropped → error_rate).

## Findings
- [nit] tests/sim/test_cache.gd:195: test_cache_aside_crash_still_error_free does not actually guard the `pattern == "read-through"` condition (cache_sim.gd:62). In the fixture, app_sim.gd:47 already zeroes the crashed cache's inbound, so dropping the guard (servers=0 for cache-aside too) still yields dropped=0 and the test passes. The guard is only observable in a cache-aside design with no direct app->db edge (app_sim.gd:43 then default-routes into the cache). Scenario is future-facing only; asserted behavior (cache-aside crash never errors) is correct and already covered by test_cache_aside_falls_back_when_down. Fix (optional): also assert `sim._sims["cache"].model.servers > 0`, or add a no-app->db cache-aside fixture.

## Notes
- Scope clean: only cache_sim.gd (3 code lines + doc comments) and test_cache.gd changed; no simulator/node_model/app_sim/game changes; no restore/heal; sim purity and determinism intact; static types kept.
- `factory test tests/sim/test_cache.gd`: PASS. `factory gate --item 16 --task 4`: PASS (lint, test).
