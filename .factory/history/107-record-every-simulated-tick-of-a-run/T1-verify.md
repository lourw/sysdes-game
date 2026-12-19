Verdict: PASS

## AC check
- AC1: ✅ `test_a_slow_frame_loses_no_ticks` (tests/game/test_run_view.gd:59) collects snapshots from `snapshot_ready` and asserts exact ordered tick arrays: one 1.0s frame at 1x yields [0,1,2,3,4] (matches SimClock's 5 ticks/s, game/run/sim_clock.gd:8), and two more frames yield exactly 0-11 with processing stopped. Regression-proof: under the old code the first frame emitted only the last snapshot ([4]), so the test fails pre-fix. Normal sub-tick frames remain covered by `test_start_emits_snapshots_and_stops_at_length` (0.05s frames, exactly `length` snapshots). Focused test passes; full gate (lint+test) passes.
- AC2: ✅ `_update_dots`, `_update_nodes` and `_hud.show_snapshot` stay after the loop, once per frame, with the last-stepped `snap` (game/run/run_view.gd:66-70). The only other `snapshot_ready` consumer is game/main.gd:58, which appends to an array — no per-tick UI refresh is introduced.

## Findings
- [nit] tests/game/test_run_view.gd:67: multi-tick emission is tested only at 1x. Speed only changes how many ticks `SimClock.advance` hands out (capped at 20/call, carried remainder is stepped and emitted on later frames, so none are lost at 4x), so this is coverage polish, not a gap in the fix.

Scope: diff is 3 lines in game/run/run_view.gd plus the test; `sim/` and `game/main.gd` untouched, as constrained. No leftover debug code.
