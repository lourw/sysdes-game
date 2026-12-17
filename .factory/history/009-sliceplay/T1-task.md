## Goal
A data-driven slice level tuned so scaling out matters.
## Read first
- `docs/03-simulation-model.md:317-337`: Steady Growth sanity check
- `sim/simulator.gd`
## Do
- `data/levels/sourdough_slice.json`: id, name, `length` 600, `curve` from 200 to 800 req/s, `read_share` 0.9, `starting_cash`, `revenue_per_request`, `ticks_per_month`, `targets: {p99_ms, error_rate}`.
- `sim/slice_result.gd`: static `evaluate(snapshots, level) -> {passed, reason}`. p99 must hold in every 10-tick window, error rate over the whole run, and final cash must be >= 0.
- Tune the numbers until the tests pass. Check the DB M unit capacity is enough at 800 req/s.
## Verify
Add `tests/sim/test_slice_level.gd`: `test_one_app_fails`, `test_three_apps_pass`, `test_one_app_scaled_in_time_passes`.
## Constraints
- ~80 lines across 3 files.
