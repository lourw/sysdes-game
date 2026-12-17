## Goal
The owner can read real browser numbers.
## Read first
- `game/run/dot_layer.gd`
- `game/main.gd`
## Do
- `game/run/perf_probe.gd`: collects frame deltas, and every 5 seconds prints `perf: avg X ms, worst Y ms, dots N` and shows it in a corner label.
- Enable with `--perf` in the user args or, on web, `perf=1` in `window.location.search` via `JavaScriptBridge`. In perf mode, force 2,000 dots.
## Verify
- `tests/game/test_perf_probe.gd`: `test_reports_average_and_worst`, fed with fixed deltas.
- Write the steps for measuring in Chrome under the spike checklist in `docs/04-tech-stack.md`.
## Constraints
- ~60 lines.
