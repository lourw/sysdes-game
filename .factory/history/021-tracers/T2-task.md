## Goal
Report p50, p95 and p99 for each tick from that tick's 200 tracer totals, and delete the old "4.6 × wait along the slowest path" approximation. Covers AC2's overall-percentile half: a single M/M/1 node's p99 must land within 10% of theory.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:145` and `sim/simulator.gd:208-222`: `_p99()` — the approximation to remove and its only call site.
- `sim/snapshot.gd` (all 24 lines): `p99` field and `to_dict()`.
- `sim/tracers.gd`: the T4-wired `snap.tracer_totals` (Array of 200 floats, seconds).
- `tests/sim/test_simulator.gd:70-98`: `test_snapshot_has_all_metrics` — the p99 assertion at :87-89 encodes the old approximation and must be updated.
- `sim/node_model.gd:49-58`: Sakasegawa wait, needed for the hand-math below.

## Do
- `sim/tracers.gd`: add
  - `static func percentile(sorted_vals: Array, q: float) -> float` — nearest-rank: `0.0` if empty, else index `int(ceilf(q * float(sorted_vals.size()))) - 1` (clamped to `>= 0`).
  - `static func percentiles(vals: Array) -> Dictionary` — sorts a copy, returns `{"p50": ..., "p95": ..., "p99": ...}` via `percentile()`.
- `sim/snapshot.gd`: add `var p50: float = 0.0` and `var p95: float = 0.0` (seconds, from tracers; comment like `p99`'s); add `"p50"` and `"p95"` to `to_dict()`. `p99` keeps its name so `sim/slice_result.gd` keeps working untouched.
- `sim/simulator.gd`: delete `_p99()` and its call; where tracer results are stored (T4 block after `_backward_pass`), do `var p: Dictionary = Tracers.percentiles(snap.tracer_totals)` and assign `snap.p50/p95/p99`.
- `tests/sim/test_simulator.gd:87-89`: replace the approximation comment and `assert_almost_eq(s.p99, 0.0642, 0.001)` with tracer-based checks for the two_apps tick 0: `s.p50 <= s.p95 and s.p95 <= s.p99`; `0.04 < s.p99 < 0.25` (constant path = lb 0.001 + app 0.02 + db 0.01 + 3 edges × 0.001 = 0.044 s; mean wait 0.0067 s on the app); also assert `d["p50"] == s.p50` and `d["p95"] == s.p95` next to the existing `d["p99"]` line.

## Verify
Append to `tests/sim/test_tracers.gd`:
1. `test_percentile_hand_math`: `vals = range(1, 201)` as floats → `percentiles(vals)` gives p50 = 100, p95 = 190, p99 = 198; empty array → all three 0.0.
2. `test_p99_matches_mm1_theory` (AC2): design `client -> db` (db `{"size": "M"}`, count 1 = one M/M/1 server), level `{"curve": [[0, 400.0], [300, 400.0]]}` (no noise), seed 4242. Hand math: db service 1/1200 s, rho = 400/1200 = 1/3, Sakasegawa wait = (1/1200) · (1/3)^(sqrt(4)-1) / (1 − 1/3) = 1/2400 s, constant every tick. A tracer is client 0 + edge 0.001 + db(0.01 + Exp(mean 1/2400)), so theory p99 = 0.011 + ln(100)/2400 = 0.0129188 s. Step 300 ticks, average the per-tick `snap.p99`, assert it is within 10% of 0.0129188 (sample noise at 200×300 draws is ~1%).
Run `factory test tests/sim/test_tracers.gd`, then the full gate — `tests/sim/test_slice_level.gd` (p99 target breach) and `tests/game/test_hud.gd` must still pass.

## Constraints
- Expected size: ~60 changed lines across 5 files. Stop and report if much bigger.
- Percentile method is nearest-rank exactly as specified — tests hand-compute against it.
- Don't touch: `sim/slice_result.gd`, `game/`, `sim/node_model.gd`, the tracer walk itself.

## Out of scope
- Per-endpoint reporting (T3). Tracer timeout counting (docs/03:244). Changing the HUD (it reads `snap.p99`, unchanged). No doc change: docs/03 §6 already describes tracer-based percentiles — this task makes the code match the doc.
