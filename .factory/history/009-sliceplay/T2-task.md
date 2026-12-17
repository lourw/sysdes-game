## Goal
One playable flow from empty canvas to result.
## Read first
- `game/main.tscn`
- `game/build/build_view.gd`, `game/run/run_view.gd`
- `sim/slice_result.gd`
## Do
- `game/main.gd`: states `build`, `run`, `result`. Start with a Client already placed. Launch is disabled until a path from Client to DB exists.
- The result panel shows pass or fail, the reason, final cash, and Retry. Retry returns to an empty canvas.
## Verify
Add `tests/game/test_main_flow.gd`: `test_launch_needs_a_complete_path`, `test_run_ends_in_result`, `test_retry_resets_the_canvas`.
## Constraints
- ~80 lines.
