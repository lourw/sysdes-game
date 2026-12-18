## Goal
Create `sim/scorer.gd` (`class_name Scorer`) that decides pass/fail for a finished run — p99 target in every 10-tick window (with the Chaos recovery grace of docs/03 §10), whole-run error rate, final cash ≥ 0 — and replace `sim/slice_result.gd` with it. This is the scoring rules text of docs/03 §10 (lines 371-381); the docs already state it, so no doc change.

## Read first (only these; use the line ranges)
- `sim/slice_result.gd:1-37`: the whole current check — copy its semantics and reason-string wording.
- `sim/snapshot.gd:1-43`: snapshot fields (`p99` is **seconds**, `error_rate`, `cash`) and the Snapshot-or-Dictionary `_num` trick.
- `docs/03-simulation-model.md:371-381`: §10 target table — p99 in every 10 s window with "recovery grace of N windows" for Chaos levels, error rate over the whole run, cash ≥ $0 at the end.
- `docs/02-core-loop.md:93-98`: star rules — context only, T2 implements them.
- `tests/sim/test_slice_level.gd:34-66`: `_snaps` helper and the three end-to-end pass/fail tests that call the evaluator; rename the call, change nothing else.

## Do
- New `sim/scorer.gd`, `class_name Scorer extends RefCounted`, same static entry point: `evaluate(snapshots: Array, level: Dictionary) -> Dictionary` returning `{"passed": bool, "reason": String}`. Empty snapshots → `{"passed": false, "reason": "no snapshots"}`.
- p99: window `w` = snapshots `[w*10, w*10+10)` (keep `const WINDOW := 10`). A window fails when its peak `p99` (seconds) exceeds `float(targets.p99_ms) / 1000.0`. The level may carry `targets.grace_windows` (int, default **0**): the run fails on p99 only when failed windows exceed the grace. Keep a reason naming `p99`, the peak in ms and the window's start tick.
- Error rate: mean of per-tick `error_rate` over **all** snapshots vs `targets.error_rate` (absent → INF). Keep slice_result's mean and its reason wording — do NOT switch to total-errors/total-requests; snapshots carry no request counts, so that's a later change.
- Solvency: last snapshot's `cash < 0` fails, same reason wording.
- Accept Snapshot objects or their `to_dict()` form (copy `_num`).
- `git rm sim/slice_result.gd sim/slice_result.gd.uid` after the call sites move.
- Update the two call sites: `game/main.gd:96` and `tests/sim/test_slice_level.gd:44,52,65` (`SliceResult.evaluate` → `Scorer.evaluate`). No other code references SliceResult.

## Verify
- New `tests/sim/test_scorer.gd` with hand-built `Snapshot`s (set `p99`, `error_rate`, `cash` directly; targets `{"p99_ms": 150, "error_rate": 0.01}` = budget 0.150 s). Assert:
  - `test_empty_fails`: no snapshots → not passed.
  - `test_clean_run_passes`: 30 snapshots, p99 0.100, err 0.0, cash 5 → passed.
  - `test_p99_at_target_passes`: one snapshot p99 exactly **0.150** → passed (rule is ≤).
  - `test_p99_breach_fails`: snapshot at index 12 (window 1) p99 0.160, rest 0.100 → not passed, reason contains `p99`.
  - `test_grace_windows`: 30 snapshots. One failing window (p99 0.160 at index 3) with `grace_windows: 1` → passed. Two failing windows (p99 0.160 at indices 3 and 13) with `grace_windows: 1` → not passed. Same two failing windows with `grace_windows: 2` → passed.
  - `test_error_rate_diluted_passes`: 30 snapshots, one at err 0.02 rest 0.0 → mean 0.02/30 = 0.000667 ≤ 0.01 → passed (whole-run rule dilutes one bad tick).
  - `test_error_rate_fails`: 30 snapshots, one at err **0.31** rest 0.0 → mean 0.31/30 = 0.01033 > 0.01 → not passed, reason contains `error`.
  - `test_negative_cash_fails`: all targets met, last snapshot cash −1 → not passed, reason mentions cash.
- `factory test tests/sim/test_scorer.gd` and `factory test tests/sim/test_slice_level.gd` (the three renamed tests must pass unchanged: one-app fails on p99, three-apps pass, scaled-in-time passes), then `factory gate`.

## Constraints
- Expected size: ~55 new lines (`sim/scorer.gd`), ~65 (`tests/sim/test_scorer.gd`), 4 changed lines at the two call sites, minus the deleted `slice_result.gd(.uid)`. Much bigger → stop and report.
- `sim/` stays pure: `RefCounted` only, no `Node`/`SceneTree`/`res://game`; static types everywhere.
- No randomness at all in the scorer.
- Godot writes `sim/scorer.gd.uid` and `tests/sim/test_scorer.gd.uid` on import — commit them (the make targets run the import; a bare godot call does not).
- Keep reason strings containing the same keywords the old tests grep for (`p99`, `error`, `cash`).

## Out of scope
- Stars, `was_in_debt`, `cash_target`, `bonus_event` — T2 adds them. Do not read those fields yet.
- No changes to `game/main.gd` beyond the one-line call rename; no result-UI star display.
- No weighting error rate by request counts; no first-failing-window cause chain (docs/03 §10 debrief is a later item).
