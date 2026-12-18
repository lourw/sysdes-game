Verdict: PASS

## AC check
- AC2: ✅ `test_cdn_hits_end_at_the_edge`: client→cdn→app→db at 100 req/s, weights cdn>app=5 (miss share), thr=100 → band [5,100] gives p(absorb)=0.95; asserts all 200 visit cdn and 1..30 visit app (mean 10, P(0)≈4e-5). Regression check: dropping the band makes all 200 walk to app → assert_between(200,1,30) fails. Absorption math matches packet exactly (`thr > acc*(1+1e-6)`, `u >= cum[dd.size()-1]`, no EDGE_LATENCY on absorb).
- AC3: ✅ `test_tracers_end_at_a_queue`: real Simulator run, 20 steps at 800 req/s; asserts no tracer visits worker and p99 < 0.1. Discriminating: queue→worker weight is 800, not 0 (base `outbound_shares` returns {} → simulator fallback `edge_multiplier/downs.size()` = 1.0, sim/simulator.gd:518-521; nothing is booting since boots only come from operations), so without the `decouples_callers()` guard the old code sets dests[queue] and every tracer rides the worker (rho=800/400=2, growing wait) → both assertions fail.

## Constraint checks
- sim/simulator.gd untouched ✅; ~21 changed lines in sim ✅; docs/03 updated in same commit per CLAUDE.md ✅.
- One draw per hop preserved (absorption reuses the branch draw); tables built once per tick, so perf guard intact.
- Back-compat: nodes dicts without "throughput" give thr=0 → no band → old behavior; App's DB-unit edges (acc > thr) correctly get no band.

## Findings
- [nit] tests/sim/test_tracers.gd:150 (`test_tracers_end_at_a_queue` header comment): "the weight to the worker stays 0" is false — the weight is 800, and that is exactly why the test fails without the fix. Scenario: a future reader trusting the comment might "simplify" the test window or trust that zero weights cover the case. Fix: drop the boot/zero-weight clause; the stop is structural because Queue never gets dests.
- [nit] sim/tracers.gd:140: the absorbed-return correctly skips EDGE_LATENCY, but no test pins the absorbed tracer's total (CDN test checks visits only), so a refactor adding edge latency before the absorb check would pass. Scenario: absorb path returns `total + EDGE_LATENCY` → all green. Fix: assert an absorbed tracer's total equals base[c]+base[cdn] in the hand-built CDN test.

Gate: `factory gate --item 103 --task 2` PASS (lint, test); focused test file PASS.
