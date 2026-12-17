## Goal
Prove that a player can launch, operate and retry a run with the mouse.

## Read first (only these)
- `tests/helpers/player_input.gd`
- `tests/game/test_main_flow.gd`: helpers, and how a short run is set up
- `game/main.gd`, `game/run/run_view.tscn`

## Do
- Add `tests/game/test_run_input.gd`. Perform every player action with the helper, setup included: wire by dragging and launch by clicking. Never emit a signal in its place.
- Use `m._launch` for the Launch button, and `m.find_child("AddServer", true, false)` for "+ server": queued items move both in the scene tree.

## Verify
- `test_clicking_launch_starts_the_run`: the state becomes "run".
- `test_clicking_4x_speeds_up_the_run`: `m._run._clock.speed` is 4.0, and clicking 1× brings back 1.0.
- `test_clicking_add_server_queues_it`: the simulator's action log gets one `add_app`.
- `test_clicking_retry_returns_to_build`: after a 3-tick run the state becomes "build".
- `factory test tests/game/test_run_input.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~80 changed lines in 1 file. If it's much bigger, stop and report.
- If an action really doesn't work, fix it only if the fix is under 10 lines in `game/`. Otherwise report it as blocked.
- Don't touch: `sim/`, `addons/`
