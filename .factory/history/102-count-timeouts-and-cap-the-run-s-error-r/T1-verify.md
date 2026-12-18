Verdict: PASS

## AC check
- AC1: ✅ `test_timeouts_count_in_the_run_error_rate` (tests/sim/test_backpressure.gd:205) is a genuine regression test: it asserts app/db `dropped` are both 0.0, so with the old formula `errors/emitted` the rate is 0.0 vs the asserted 1.0 (tol 0.0001) — it fails pre-fix, passes post-fix. Confirmed via `factory test`.
- AC2: ✅ `test_error_rate_never_exceeds_one` asserts `snap.error_rate == 1.0` (old code yields 1200/400 = 3.0) and `assert_between(node.error_rate, 0, 1)` for every node (old code: app = 3.0 via amplified edge). Caps at sim/simulator.gd:681 (all nodes, and capped `err[id]` is what propagates upstream at :667) and :699 (client after timeouts) cover every writer — `rg` shows no other code sets snapshot `error_rate`; guards for `emitted == 0` and `crate == 0` exist.

## Packet conformance
- Sum of `timeout_errors` happens after `_backward_pass` (simulator.gd:530 call, :574-578 sum) — correct order.
- Revenue untouched: single consumer `_successful_actions(emitted, snap.error_rate)` at :585; no second formula added.
- test_failover.gd expectation change (2.0 → 1.0) carries a hand-recomputed comment and keeps the 0.0001 tolerance — allowed, not loosened.
- Constraints: only `sim/simulator.gd` (~14 lines) + 2 test files; `sim/slice_result.gd` and `game/` untouched.

## Tests run
- `factory test tests/sim/test_backpressure.gd` — PASS
- `factory test tests/sim/test_failover.gd` — PASS
- `factory gate --item 102 --task 1` — PASS (lint, test incl. slice tests)

## Findings
None blocking.
- [nit] sim/simulator.gd:577: a request both dropped downstream and timed out counts twice in `(errors + timed_out)`; the 1.0 cap bounds the damage and the packet mandates exactly this formula, so behavior matches spec — noting only in case double-counting matters for a future per-node breakdown.
