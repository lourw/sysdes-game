## Goal
Connections in the editor match the edges in the design.
## Read first
- `game/build/build_view.gd`
- `sim/design.gd` (`add_edge`)
## Do
- Handle `connection_request` and `disconnection_request`. Call `design.add_edge`, and connect visually only when it returns "".
- Show the reason in a status label at the bottom for 3 seconds.
- Right-click a wire or drag it off a port to disconnect (`right_disconnects`).
## Verify
In `tests/game/test_build_view.gd`: `test_wiring_adds_edge`, `test_cycle_shows_reason_and_draws_no_wire`. Emit the signals directly.
## Constraints
- ~50 lines across 2 files.
