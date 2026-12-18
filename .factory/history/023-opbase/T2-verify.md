Verdict: PASS

## AC check
- AC2 (costs money while booting, traffic only after health check): ✅
  - Cost half: `test_booting_app_costs_money` (tests/sim/test_simulator.gd:152) passes untouched — cash is charged at order time via `charge_running` in `start()` (sim/operations/provision_operation.gd:24).
  - Traffic half: `test_provision_phases` (tests/sim/test_operations.gd:55) proves phase transitions booting→health_check→in_rotation, `rho == 400/300` held through ticks 0..64 (no capacity during health check), booting counts 65→[5]→[1], and only at tick 65 does `rho == 400/600` with `operations.is_empty()`. Hand-computed values, would fail if the join moved earlier or the phase was skipped.

## Test evidence
- `factory test tests/sim/test_operations.gd` PASS; `factory test tests/sim/test_simulator.gd` PASS; `factory test tests/sim/test_slice_level.gd` PASS.
- `factory gate --item 23 --task 2`: PASS (lint, test).
- `test_new_app_serves_after_65_ticks`: recomputed by hand — tick 58 booting [7], tick 64 booting [1] and backlog 6500 (65 ticks x +100), tick 65 booting [] rho 400/600 backlog 6300 (6500−200). Matches.
- `test_provision_progress_monotonic`: progress 0.0 at tick 0, strictly increasing across 0/30/60, == 1.0 at 65; holds the RefCounted past sim drop-out. Non-tautological.
- `test_operation_advances_and_exits_when_done` verifies `boot_remaining` spans both phases (65→1), so the booting HUD list needs no change.

## Findings
- [nit] `tests/sim/test_slice_level.gd:56-66`: packet said comment-only, but the test was renamed and the scenario changed from `_design(1)`+1 order to `_design(2)`+1 order. The packet's premise was wrong: at t=60 the curve is 260 req/s (rho 0.87 on one App S) and the 5 extra health-check ticks push the t=60 window's p99 over the 150 ms target (level json `p99_ms: 150`), so some change was forced. The new test is not tautological — it still fails if the provisioned server never joins (800 req/s > 600 capacity after t=400) — but it no longer probes boot timing at the edge; that timing is covered by `test_new_app_serves_after_65_ticks`.
- [nit] `sim/operations/provision_operation.gd:27-36`: `advance()` uses a single `_done_at` (= start + TOTAL_TICKS) with a `tick >= _started_at + BOOT_TICKS` phase switch instead of the packet's re-chunked `_done_at`. Behavior is identical and keeps `boot_remaining` counting to rotation; no action needed.

## Constraints
- Diff is 4 files, production code ~27 lines; rest is the requested test code. `run_view.gd`, game tests, `_make_operation` untouched; action string stays `"add_app"`, `kind == "provision"`. No new sim API, no Snapshot/game changes, static types kept, `sim/` pure, no randomness added.
