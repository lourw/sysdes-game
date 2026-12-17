Verdict: PASS

## AC check
- AC1: ✅ `tests/sim/test_slice_level.gd` loads the real `data/levels/sourdough_slice.json` via FileAccess (`_level`, lines 11-21, also pins length=600, curve 200→800, read_share=0.9, both targets). `test_one_app_fails` runs a real 600-tick sim with one App S and asserts `passed == false` with reason containing "p99"; `test_three_apps_pass` asserts pass with three Apps. Not tautological: `evaluate` checks p99 before error/cash, so the reason assertion pins the failure mode. Hand-check agrees: one App S (mu=300) breaks the 150 ms p99 budget at ρ≈0.89 (t≈66, before saturation at t=100); three Apps peak at p99≈82 ms and end cash ≈ +$250. If tuning broke either side, these tests would flip.

Gate: `factory test tests/sim/test_slice_level.gd` PASS; `factory gate --item 9 --task 1` PASS (lint + test).

Packet compliance: all JSON fields present; `SliceResult.evaluate(snapshots, level) -> {passed, reason}` with 10-tick p99 windows, whole-run error rate, final cash >= 0; all three required tests present; sim/ purity holds (RefCounted, statics, no Node). No debug leftovers, no scope creep (.uid files are Godot-generated).

## Findings
- [nit] `sim/slice_result.gd:23`: error rate is the unweighted mean of per-tick `error_rate` values, not total errors / total requests. On the 200→800 ramp these differ; a late-run outage is under-weighted. Spec ("over the whole run") is ambiguous, no test distinguishes. Fix: if traffic-weighting is wanted, accumulate `errors` and `emitted` instead.
- [nit] `tests/sim/test_slice_level.gd:57`: comment says the curve outgrows one App's "300 req/s at t=100", but the p99 budget is actually breached at ~266 req/s (t≈66), only 6 ticks after the t=60 boot lands (p99 at t=59 ≈128 ms vs 150 ms budget). The test is deterministic and passes, but the stated margin is wrong; a small curve/boot retune flips it silently. Fix: correct the comment or boot a tick or two earlier.
- [nit] `sim/slice_result.gd:31-37`: `_num` defaults a missing key to 0.0, so a JSON replay missing `cash` silently passes the cash check. Consider failing on absent keys.
