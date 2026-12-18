Verdict: PASS

## AC check
- AC2: ✅ `test_queue_stops_the_coupling` — app.response_time == app.latency + queue.latency (±0.001) and < 0.1; app.throughput ≥ 99 while control (no queue) is capped < 5.0; queue.response_time > 1.0 (lag preserved); db.backlog > 0. Fails without the fix: rt would be ≈2.0 and the Little's Law cap (15/2.0 = 7.5) closes.

## Findings (FAIL only if at least one is blocking)
- [nit] `tests/sim/test_backpressure.gd:106`: `assert_gte(throughput, 99.0)` keeps the packet's threshold from a 100 req/s scenario; at 600 req/s offered, `>= 594` would pin the "cap stays open" claim tightly (still fails without the fix at 7.5, so behavior coverage is fine).
- [nit] `tests/sim/test_backpressure.gd:103`: comment arithmetic slip — 15 / 0.0221 ≈ 678.7, not 679.7.

## Notes (verified, not findings)
- Packet's prescribed topology/assertions were impossible as written: db M×10 = 12000/s vs 100 req/s × 1.2 amplification = 120 units/s (never overloads), and queue mu = 20000/s with per-node throughput independent of downstream saturation means `queue.backlog > 0.0` can never pass in this scalar model. The builder re-sized (app M×3, db S, 600 req/s) and documented both facts in-code; hand-math re-checked (backlog +100/tick, wait 2.0 s at tick 9).
- `snap.nodes.has(d)` guard present; `w_err` and `snap.error_rate` untouched; queue's own snapshot response_time still includes downstream (asserted); test diff purely additive (existing tests byte-identical); docs Queue row updated same commit; static types kept.
- `factory test tests/sim/test_backpressure.gd` PASS; `factory gate --item 20 --task 2` PASS (lint + full test suite incl. test_queue.gd, test_backward_pass.gd).
