Verdict: PASS

## AC check
- AC2: ✅ `?perf=1`/`--perf` enable (`perf_probe.gd:19-25`), forced 2,000 dots (`run_view.gd:24-28` → `dot_layer.gd:49-50`, exact-target `_apportion`), avg/worst printed to console + corner label every 5 s (`perf_probe.gd:45-54`).
  - `test_reports_average_and_worst`: exact-string assert with hand-computed numbers (5000/3 → 1666.67, worst 2000.00); fails if avg, worst, window, or format break.
  - `test_reports_dot_count_with_forced_dots`: hand-computed 700/1000×2000=1400 split, `visible_dots()==2000` proves the multimesh count; probe line reports `dots 2000`.
  - Enable detection itself is untested (needs web runtime / user args); packet's Verify only required the fed-deltas test, which exists. Docs Chrome steps added under the spike checklist and `tests/sim/test_perf.gd` referenced there exists.
- Gate: `factory gate --item 10 --task 2` → lint PASS, test PASS. Focused `factory test tests/game/test_perf_probe.gd` → PASS.

## Findings (FAIL only if at least one is blocking)
- [nit] `tests/game/test_perf_probe.gd:21-23`: the post-report check only feeds 0.5 s, so it catches a missing `_elapsed` reset but not a missing `_sum/_worst/_count` reset. Scenario: delete `perf_probe.gd:52-54` (keep `_elapsed = 0.0`) → `record(0.5)` returns early, text unchanged, test still passes, yet the next window's avg would mix in the old 5 s. Fix: feed enough deltas to close a second window and assert the new avg uses only fresh frames.
- [nit] `game/run/perf_probe.gd:24`: `"perf=1" in search` is a substring match; `http://.../?perf=10` or `?xperf=1` also turns perf mode on. Fix: parse the query (or match `(^|&)perf=1(&|$)`).
- No scope creep: dot_layer/run_view edits are the minimum wiring for "force 2,000 dots"; `_apportion` correctly gives zero-rate edges nothing and always sums to target; perf_probe.gd is 55 lines (≤ ~60); no debug leftovers; sim/ untouched.
