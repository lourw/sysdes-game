Verdict: PASS

## AC check
- AC1: ✅ `test_rate_interpolates_and_holds` (tests/sim/test_traffic.gd) pins first-keyframe (0→1000), flat (60→1000), rising ramp (122→3800 = 1000+7000·2/5, hand-recomputed correct), falling ramp (230→4750 = 8000−6500·30/60), and hold-after-last (300→1500). A step-instead-of-interpolate or extrapolate-instead-of-hold regression fails these. `test_empty_curve_is_zero` covers the empty-curve path. Tests exercise the real Traffic→TrafficCurve path, not tautologies.

## Evidence
- Worktree clean at ad0177b; files match the diff byte-for-byte (`git diff` vs commit: empty).
- `factory test tests/sim/test_traffic.gd`: PASS.
- `factory test tests/sim/test_simulator.gd`: PASS (no numeric regression from the inline→Traffic swap).
- `factory gate --item 13 --task 1`: PASS (lint + test).
- Constraints: 50 insertions / 1 deletion across 5 files, within the ~55 budget. sim/traffic.gd is RefCounted-only, statically typed, doc comment points at docs/03 §2. `sim/curve.gd` and docs untouched. Simulator's own `_rng` intact (sim/simulator.gd:15); inline call replaced at sim/simulator.gd:87. `_noise`/`_rng` unused — intended per packet (T2). No debug code. `.uid` files follow repo convention.
