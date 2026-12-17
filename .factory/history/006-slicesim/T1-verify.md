Verdict: PASS

## AC check
- AC1: ✅ `test_one_app_saturates_at_400`: single App S (μ=300) at 400 req/s → rho=4/3>1, backlog 100→300 over 3 ticks (grows at 100/tick = in−capacity, the only physically possible growth at 400 in / 300 cap; AC's "grows at 400 req/s" reads as "grows at [input] 400 req/s", matching packet test names `*_at_400` and docs/05 "ρ ≥ 1 → backlog grows"). `test_two_apps_are_stable_at_400`: 200/App, backlog 0, rho 2/3, DB 480/1200. Both would fail if split, amp (rate×1.2), or backlog accumulation broke.
- AC2: ✅ `test_snapshot_has_all_metrics`: all 7 NodeModel keys + `healthy` per node, all 5 `"from>to"` edge rates, p99=0.0642 (hand-recomputed: 0.001+0.02+4.6·0.00667+0.01+4.6·0.000556), error_rate, cash, `to_dict()` keys. Tests are non-tautological (independent constants); focused test PASS, gate PASS (lint, test).

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/simulator.gd:79`: p99 takes max over every node's best_at, not only paths starting at a client. Scenario: design with client→db plus a disconnected App node → best_at[app]=0.02 (base) beats the real client path (~0.012) and is reported as p99. Not reachable in this slice's connected test designs. Fix: seed the max only from nodes whose type is "client" (or nodes with no upstream).
- [nit] `sim/simulator.gd:11,20`: `_rng` is created and seeded but never used; rng_seed is currently a no-op. Acceptable for this slice (no randomness yet; AC3 actions are T3), but a stale seed silently looks honored. Consider a comment noting randomness arrives with later tasks.
- [nit] Packet budget "~80 lines plus tests": simulator.gd is 94 lines even after moving curve sampling to `sim/curve.gd` (19). The packet prescribes exactly that move for overrun, so this is compliant in spirit; flagging only for future growth.

No debug output, no global `randf/randi`, `sim/` stays RefCounted-pure (lint passes). §9 constants (LB 50000/1ms, App S/M/L 300/700/1500/20ms, DB S/M/L 500/1200/3000/10ms) match docs/03 §9 exactly.
