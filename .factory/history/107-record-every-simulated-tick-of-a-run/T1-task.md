## Goal
No tick is lost between the sim and its listeners.
## Read first (only these)
- `game/run/run_view.gd` (`_process`): the step loop
- `game/run/sim_clock.gd`: up to 20 ticks per call
- `tests/game/test_run_view.gd` (`test_start_emits_snapshots_and_stops_at_length`): style
## Do
- Emit `snapshot_ready` right after each `_sim.step()`, before the end-of-run check can break the loop.
- Keep `_update_dots`, `_update_nodes` and `_hud.show_snapshot` after the loop, once, with the last snapshot. Emit nothing there.
## Verify
- Add `test_a_slow_frame_loses_no_ticks` in `tests/game/test_run_view.gd`: length 12, one `_process(1.0)` at 1x gives snapshots with ticks 0-4, and two more calls give exactly 0-11.
- `factory test tests/game/test_run_view.gd`, then the full gate.
## Constraints
- Expected size: ~5 changed lines plus the test. Don't touch `sim/` or `game/main.gd`.
