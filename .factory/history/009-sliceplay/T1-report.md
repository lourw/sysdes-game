Status: done
Gate: PASS (lint, test)
## Changed
- `data/levels/sourdough_slice.json` (new): slice level data — length 600, curve [[0,200],[600,800]] req/s, read_share 0.9, starting_cash 100, revenue_per_request 0.002, ticks_per_month 600, targets {p99_ms: 150, error_rate: 0.01}.
- `sim/slice_result.gd` (new): static `SliceResult.evaluate(snapshots, level) -> {passed, reason}`. p99 checked as the max over every 10-tick window, error rate averaged over the whole run, final snapshot cash >= 0. Accepts Snapshot objects or their to_dict()/JSON form. `.uid` committed alongside.
- `tests/sim/test_slice_level.gd` (new): loads and shape-checks the JSON, runs full 600-tick sims. `.uid` committed alongside.
## Tests
- `test_one_app_fails` in `tests/sim/test_slice_level.gd`: one App S (300 req/s) vs the 200→800 curve saturates at t=100; p99 crosses 150 ms around t≈66 (window peak ≈476 ms) → evaluate fails with reason containing "p99".
- `test_three_apps_pass`: three Apps (900 req/s) peak at ≈82 ms p99 at t=599, 0% errors, final cash ≈ $249 → pass.
- `test_one_app_scaled_in_time_passes`: one App, two `add_app` queued at t=0 (boot at t=60, before the 300 req/s crossing at t=100); worst window ≈128 ms < 150 ms → pass.
- Tuning: DB M carries the peak's 800 × 1.2 = 960 units/s of its 1200 (rho 0.8, no backlog/drops), so the DB is not the slice's bottleneck. All numbers derive from the docs §9 table; no doc change needed.
## Follow-ups
- Nothing in `game/` loads `data/levels/*.json` yet; wiring the level into the UI is later work in item 9.
- `evaluate` averages per-tick error_rate equally because Snapshots don't record emitted volume; revisit if uneven-tick error weighting ever matters.
- ~112 lines across the 3 files (packet said ~80); the overage is comments and JSON shape asserts.
