Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/perf_probe.gd`: new `PerfProbe` (55 lines) — collects frame deltas, every 5 s prints `perf: avg X ms, worst Y ms, dots N` and shows it in a corner label; `PerfProbe.enabled()` checks `--perf` in user args or `perf=1` in `window.location.search` via `JavaScriptBridge` on web.
- `game/run/dot_layer.gd`: `force_dots` var forces an exact dot count (largest-remainder apportionment by rate); added `visible_dots()` accessor. Normal rate-scaled path unchanged.
- `game/run/run_view.gd`: in perf mode, forces 2,000 dots on the dot layer and adds the probe.
- `docs/04-tech-stack.md`: "How to measure in Chrome (perf mode)" steps under the spike checklist.
- `tests/game/test_perf_probe.gd`: new test file (+ generated `.uid`s, committed alongside).
## Tests
- `test_reports_average_and_worst` in `tests/game/test_perf_probe.gd`: fixed deltas 1000/2000/2000 ms report exactly `perf: avg 1666.67 ms, worst 2000.00 ms, dots 0` at the 5 s window close, nothing before, window resets.
- `test_reports_dot_count_with_forced_dots` in `tests/game/test_perf_probe.gd`: `force_dots = 2000` over 700/300 rates yields exactly 2,000 dots (1,400 on the 70% edge) and the probe logs `dots 2000`.
## Follow-ups
- Perf mode shows 2,000 dots during a run; it does not synthesize traffic when the design has zero rate (dots need at least one live edge). Left as-is since the packet didn't dictate idle behavior.
- Corner-label styling (font size, backdrop) not tuned; plain white label at top-left.
