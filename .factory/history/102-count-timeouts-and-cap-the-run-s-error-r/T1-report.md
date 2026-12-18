Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd` (`step`): run error rate now sums `timeout_errors` over snapshot nodes: `snap.error_rate = minf(1.0, (errors + timed_out) / emitted)`, 0.0 when nothing emitted. Revenue already follows `snap.error_rate` (item 031's `_successful_actions`), no second formula.
- `sim/simulator.gd` (`_backward_pass`): capped each node's `error_rate` at 1.0 — both the propagated rate in the main loop and the client's rate after timeouts are added (edges carry amplified DB units, so propagated errors could exceed a node's own request rate).
- `tests/sim/test_failover.gd`: tick-100 client expectation was 2.0 — that asserted the bug itself (a 200% error rate, which AC2 forbids). Recomputed by hand in the comment: db 200/200 = 1.0 → app 200 units / 100 reqs capped to 1.0 → client 100 * 1.0 / 100 = 1.0. Tolerance unchanged.
## Tests
- `test_timeouts_count_in_the_run_error_rate` in `tests/sim/test_backpressure.gd`: client→App S→DB S, 400 req/s, read_share 0.9; nothing drops or errors, all 400/s time out at the client after 60 steps → `snap.error_rate == 1.0` (was 0.0 pre-fix; failed before the fix, passes after).
- `test_error_rate_never_exceeds_one` in `tests/sim/test_backpressure.gd`: `_chain(0)`, 400 req/s, read_share 0.0, DB crashed from tick 0 drops 1200 units → `snap.error_rate == 1.0` not 3.0, and every node's `error_rate` within [0, 1] (was 3.0 pre-fix).
- Full gate passes including the slice level tests (5403 asserts).
## Follow-ups
- None. Docs already match: docs/03:210 says timeouts count as errors; the code now does too.
