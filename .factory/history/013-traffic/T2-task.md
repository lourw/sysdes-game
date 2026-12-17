## Goal
Add seeded gaussian noise to client traffic: `rate_at` multiplies the sampled curve by `1 + noise × seeded_gaussian()` (docs/03 §2 line 94). AC2: the noise is identical for the same seed and differs for another seed.

## Read first (only these; use the line ranges)
- `sim/traffic.gd` (created by T1): members `_curve`, `_noise`, `_rng` (already seeded in `_init`), and `rate_at`.
- `docs/03-simulation-model.md:83-94`: the exact formula — "multiplied by `1 + noise × seeded_gaussian()`".
- `tests/sim/test_traffic.gd` (from T1): extend this file; keep its style.
- `tests/sim/test_simulator.gd:158-182`: the replay-determinism test that must stay green.

## Do
- In `sim/traffic.gd`, change `rate_at` to:
  `return TrafficCurve.sample(_curve, tick) * (1.0 + _noise * _rng.randfn(0.0, 1.0))`
  Exactly one gaussian draw per `rate_at` call, via the seeded `_rng` — never global `randf()`/`randi()` (project lesson: they break replays). No clamping; follow the doc formula exactly.
- No `simulator.gd` change: T1 already constructs `Traffic.new(level, rng_seed)`, and no existing test level sets `"noise"`, so all current simulator numbers stay exact.
- Docs need no change — they already specify this behavior.

## Verify
- Add to `tests/sim/test_traffic.gd` (hand-computed bounds, `assert_almost_eq` where noted):
  - `test_noise_zero_is_exact`: level `{"curve": [[0, 1000.0], [100, 2000.0]]}` (no noise key) → `rate_at(50) == 1500.0` exactly.
  - `test_same_seed_same_noise`: level with `"noise": 0.05`; two `Traffic.new(level, 12345)`; the sequences of `rate_at(t)`, t = 0..49, are equal element-wise.
  - `test_other_seed_differs`: same level, seeds 12345 vs 12346; the two 50-tick sequences differ at at least one tick.
  - `test_noise_stays_bounded`: flat curve `[[0, 1000.0], [1000, 1000.0]]`, `"noise": 0.05`, seed 7; every `rate_at(t)` for t = 0..199 is within `[700.0, 1300.0]` (0.05 × gaussian: 6σ bound, cannot legitimately fail).
- `factory test tests/sim/test_traffic.gd`, then `factory test tests/sim/test_simulator.gd`, then the full gate.

## Constraints
- Expected size: ~35 changed lines across 2 files. Much bigger → stop and report.
- Only `_rng.randfn` for randomness. Do not touch `sim/curve.gd`, `simulator.gd`, or `_init`'s signature.
- Keep `rate_at`'s return type `float` (static types everywhere).

## Out of scope
- Endpoint fan-out (T3), per-client rng instances, §7 events, noise smoothing/autocorrelation, key buckets.
