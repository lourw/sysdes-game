Verdict: PASS

## AC check
- AC1: ✅ `test_conversion_curve` hand-computes all 5 packet cases (default 1.0, exactly-at-threshold 1.0, 0.5 mid-slope, floor-0 clamp, floor-0.2 clamp); `test_step_multiplies_revenue_by_conversion` proves wiring through `Simulator.step`: same seed ⇒ same p95, `s2.conversion == maxf(0.5, 1 − 0.02 × s1.p95·1000)` computed independently of `s2`, and `delta1 − delta2 == (1 − conversion) × (delta1 + BURN)` with `BURN` matching `test_cdn_charged_in_a_run`'s hand-computed burn. Removing `revenue *= conversion` or the `snap.conversion` assignment fails the test — not tautological.

## Evidence
- Wiring order verified in `git show ce2aabce37f5:sim/simulator.gd`: `snap.p95` set ~line 466, conversion applied to full revenue (subscription payouts included) before `_econ.settle`, factor stored on snapshot after cash.
- Units consistent: snapshot p95 is seconds, caller passes `p95 * 1000.0` ms; test mirrors this.
- Defaults byte-for-byte: `test_economy.gd` passes; no-client path returns literal 1.0 and `x * 1.0` is exact.
- `factory test tests/sim/test_conversion.gd` PASS; `factory test tests/sim/test_economy.gd` PASS; `factory gate --item 32 --task 1` PASS (lint + test).
- Scope: 6 files, 102 insertions (24 sim/docs + 78 test + uid); forbidden files untouched; `.uid` committed; docs/03 §8 line added naming all three client fields; no debug code; sim stays pure/static-typed.

## Findings
- [nit] `sim/economy.gd:38-44`: a negative `conversion_slope` typo in level data silently makes revenue grow with latency (no clamping below 1.0 on the upside). LevelValidator checks are explicitly out of scope per packet, so this is data-hygiene only.

VERDICT: PASS
TASK: T1
BLOCKING: 0
TOP: none
