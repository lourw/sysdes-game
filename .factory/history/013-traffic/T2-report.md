Status: done
Gate: PASS (lint, test)
## Changed
- `sim/traffic.gd`: `rate_at` now returns `TrafficCurve.sample(_curve, tick) * (1.0 + _noise * _rng.randfn(0.0, 1.0))` — exactly one seeded gaussian draw per call, no clamping (docs/03 §2 line 94). Header comment updated since `_noise`/`_rng` are now used. Return type stays `float`; `_init` and `simulator.gd` untouched.
- `tests/sim/test_traffic.gd`: added 4 tests per packet (written first; `test_other_seed_differs` failed against the pre-change code, confirming the tests bite).
## Tests
- `test_noise_zero_is_exact`: no "noise" key → `rate_at(50) == 1500.0` exactly (exact `assert_eq`, curve 1000→2000).
- `test_same_seed_same_noise`: two `Traffic.new(level, 12345)` produce element-wise identical `rate_at(t)` for t = 0..49 (AC2, same seed).
- `test_other_seed_differs`: seeds 12345 vs 12346 differ at ≥1 tick of the 50-tick sequence (AC2, other seed).
- `test_noise_stays_bounded`: flat 1000 curve, noise 0.05, seed 7; all 200 rates within [700, 1300] (6σ bound).
- `factory test tests/sim/test_traffic.gd`: PASS (6/6). `factory test tests/sim/test_simulator.gd`: PASS, incl. `test_replayed_action_log_is_identical` — replay determinism intact since Traffic draws only from its own seeded `_rng`.
- `factory gate --item 13 --task 2`: PASS (lint, test).
## Follow-ups
- None. Endpoint fan-out (T3) and noise smoothing are out of scope per packet.
