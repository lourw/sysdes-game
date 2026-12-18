## Goal
One capped error rate that includes timeouts.
## Read first (only these)
- `sim/simulator.gd` (`step`): `errors`, `emitted`, `snap.error_rate` and the economy settle from item 031
- `sim/simulator.gd` (`_backward_pass`): node error rates and `timeout_errors`
- `tests/sim/test_backpressure.gd` (`test_timeout_below_latency_counts_errors`): style and numbers
## Do
- After the backward pass, sum `timeout_errors` over the snapshot's nodes, then set `snap.error_rate = minf(1.0, (errors + timed_out) / emitted)`, or 0.0 when nothing was emitted.
- Cap each node's `error_rate` at 1.0 in `_backward_pass`, including the client's rate after timeouts are added.
- Revenue must follow `snap.error_rate`. Item 031 already does this; don't add a second formula.
- If an existing expectation changes, recompute it by hand in a comment. Don't loosen a tolerance.
## Verify
- In `tests/sim/test_backpressure.gd`: `test_timeouts_count_in_the_run_error_rate` (client, App S, DB S in a chain, 400 req/s, read share 0.9: after 60 steps the error rate is 1.0); `test_error_rate_never_exceeds_one` (client, App L, DB S, 400 req/s, read share 0.0, DB crashed from tick 0: the error rate is 1.0, not 3.0).
- The full gate must pass, including the slice level tests.
## Constraints
- Expected size: ~15 changed lines plus tests. Don't touch `sim/slice_result.gd` or `game/`.
