Verdict: PASS

## AC check
- AC2: ✅ test_same_seed_same_noise (two Traffic(seed 12345), 50 ticks element-wise equal) + test_other_seed_differs (12345 vs 12346 differ). Both fail if noise used global randf() or an unseeded/ignored rng — verified sim/ has no randf()/randi() calls. test_noise_zero_is_exact guards the no-noise default; test_noise_stays_bounded (deterministic seed 7, 6σ bounds) guards noise scale. No tautologies.

## Evidence
- sim/traffic.gd:21 matches docs/03 §2 line 94 formula exactly: one _rng.randfn(0.0, 1.0) draw per rate_at call, no clamping, return type float, _init signature untouched.
- Commit touches only sim/traffic.gd + tests/sim/test_traffic.gd (38+/4−), within ~35-line budget; simulator.gd/curve.gd untouched as required.
- No data/ level sets "noise", so simulator numbers stay exact — test_simulator.gd passes.
- factory test tests/sim/test_traffic.gd: PASS; factory test tests/sim/test_simulator.gd: PASS; factory gate --item 13 --task 2: PASS (lint, test).

## Findings
- [nit] tests/sim/test_traffic.gd:53: comment arithmetic is garbled ("0.3 * 1000 / 5" = 60, not the 300 bound used); the [700, 1300] bounds themselves are correct (1000 × (1 ± 0.05 × 6)). Fix: rewrite comment as 1000 * 0.05 * 6 = 300.

Notes: test_same_seed_same_noise compares instances rather than pinning a golden sequence across engine versions, but that is exactly what AC2 asks and matches the packet's prescribed test.
