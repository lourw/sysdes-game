Status: done
Gate: PASS (lint, test)
## Changed
- `sim/traffic.gd`: new `Traffic` (RefCounted) — holds level curve, seeded `_rng` and `_noise` (unused until T2, per packet), `rate_at(tick)` delegates to `TrafficCurve.sample`.
- `sim/simulator.gd`: added `_traffic: Traffic` member, constructed in `_init(level, rng_seed)`; replaced inline `TrafficCurve.sample(_level.get("curve", []), snap.tick)` with `_traffic.rate_at(snap.tick)`. Simulator's own `_rng` untouched.
- `sim/traffic.gd.uid`, `tests/sim/test_traffic.gd.uid`: written by Godot import.
- `tests/sim/test_traffic.gd`: new GUT tests with the docs/03 §2 example curve.
## Tests
- Wrote `tests/sim/test_traffic.gd` first; it failed with "Could not find type Traffic" as expected.
- `test_rate_interpolates_and_holds` in `tests/sim/test_traffic.gd`: proves AC1 — 1000 at first keyframe, flat 1000 at 60, 3800 at 122 (1000 + 7000*2/5), 4750 at 230 (8000 + (1500-8000)*30/60), holds 1500 at 300.
- `test_empty_curve_is_zero` in `tests/sim/test_traffic.gd`: empty curve yields 0.0.
- `factory test tests/sim/test_simulator.gd`: PASS — existing simulator numbers unchanged (no noise in levels).
- `factory gate --item 13 --task 1`: PASS (lint, test).
## Follow-ups
- T2: apply `1 + noise * seeded_gaussian()` in `rate_at` using the already-seeded `_rng`.
- `tests/sim/test_traffic.gd.uid` also appeared from import; commit it alongside the test (packet only mentioned the sim one).
