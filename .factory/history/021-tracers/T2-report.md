Status: done
Gate: PASS (lint, test)
## Changed
- `sim/tracers.gd`: added `percentile(sorted_vals, q)` (nearest-rank: empty → 0.0, index `int(ceilf(q·n)) − 1` clamped ≥ 0) and `percentiles(vals)` (sorts a copy, returns `{"p50","p95","p99"}`), exactly as the packet specified.
- `sim/snapshot.gd`: added `p50` and `p95` fields (seconds, tracer-based comment like `p99`); `to_dict()` now carries `"p50"` and `"p95"`. `p99` keeps its name, so `sim/slice_result.gd` is untouched.
- `sim/simulator.gd`: deleted `_p99()` (the "4.6 × wait along the slowest path" approximation) and its call; in the T4 tracer block after `_backward_pass`, `Tracers.percentiles(snap.tracer_totals)` now fills `snap.p50/p95/p99`.
- `tests/sim/test_simulator.gd`: `test_snapshot_has_all_metrics` no longer asserts the old 0.0642 approximation; asserts `p50 <= p95 <= p99` and `0.04 < p99 < 0.25` (constant path 0.044 s + mean-0.0067 app wait), plus `d["p50"]`/`d["p95"]` round-trip next to `d["p99"]`.
## Tests
- `test_percentile_hand_math` in `tests/sim/test_tracers.gd`: p50=100, p95=190, p99=198 over floats 1..200 (nearest-rank hand math); empty array → all 0.0.
- `test_p99_matches_mm1_theory` in `tests/sim/test_tracers.gd` (AC2): client → db M (single M/M/1), 400 req/s flat, seed 4242, 300 ticks; Sakasegawa wait 1/2400 s constant, theory p99 = 0.011 + ln(100)/2400 = 0.0129188 s; mean per-tick `snap.p99` lands within 10%.
- Written test-first: both failed (parse error, missing `percentiles()`) before implementing.
- Focused `factory test tests/sim/test_tracers.gd` PASS; full gate `factory gate --item 21 --task 2` PASS on first attempt (includes `tests/sim/test_slice_level.gd` and `tests/game/test_hud.gd`).
## Follow-ups
- Per-endpoint p50/p95/p99 reporting is T3 (out of scope here); `percentiles()` currently only feeds the overall numbers.
- The packet's `0.04 < p99 < 0.25` was implemented with GUT's inclusive `assert_between`; values are far from the bounds so semantics don't differ in practice.
