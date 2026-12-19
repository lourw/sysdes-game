Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/run_view.gd`: `snapshot_ready.emit(snap)` now fires right after each `_sim.step()` inside the `_process` loop, before the end-of-run check can break it; `_update_dots`, `_update_nodes` and `_hud.show_snapshot` stay after the loop, once per frame with the last snapshot, and emit nothing.
- `tests/game/test_run_view.gd`: added `test_a_slow_frame_loses_no_ticks`.
## Tests
- `test_a_slow_frame_loses_no_ticks` in `tests/game/test_run_view.gd`: length 12, one `_process(1.0)` at 1x emits snapshots with ticks 0-4, and two more calls emit exactly 0-11 in order, then the view stops. Failed before the fix (emitted only [4, 9, 11], the last tick per frame), passes after.
- Existing `test_start_emits_snapshots_and_stops_at_length` and the full gate (lint + all tests) still pass.
## Follow-ups
- None. Docs needed no change: behavior now matches docs/03 §1 as intended; nothing outside the packet was touched.
