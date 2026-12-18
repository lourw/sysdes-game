## Goal
Launch must leave the player's canvas on screen. RunView becomes a transparent overlay that puts metrics on the canvas's own nodes instead of spawning copies. Dots may be misplaced after this task; T6 puts them on the wires.

## Read first (only these)
- `game/run/run_view.gd`: the whole file
- `game/run/run_view.tscn`: the root, `Nodes` and `Dots`
- `game/main.gd` (`_on_launch_pressed`, `_set_state`)
- `game/main.tscn` (`Result`)
- `tests/game/test_run_view.gd`, `tests/game/test_main_flow.gd`
- `docs/05-mvp-scope.md:60`: the "Minimal run view" row

## Do
- Change `start` to `start(canvas: BuildView, level: Dictionary, rng_seed: int)`, store `_canvas`, and use `canvas.design`.
- Delete `_spawn_nodes`, `_node_widgets` and the `Nodes` scene node.
- In `start`, for each design id take `canvas.component(id)`, connect `add_server_pressed` if it isn't connected yet, and call `set_running(true)`. `_update_nodes` calls `show_metrics` on the same nodes. When the run reaches its length, call `set_running(false)` on them.
- Set `mouse_filter = 2` on the RunView root and on `Result`, or they block the canvas.
- In `main.gd`, pass `_build` to `start`. In `_set_state`, stop changing `_build.visible`, and show `_run` whenever the state isn't "build".
- In the doc row, say the run happens on the build canvas.

## Verify
- In `test_run_view.gd`, replace `_design()` with a helper that returns a BuildView holding a wired client and app.
- In `test_main_flow.gd`, change `test_run_ends_in_result`: `m._build.visible` is true in both "run" and "result", and every component has a `Metrics` child at the end. Replace `_node_widgets["app_1"]` with `m._build.component("app_1")`.
- `factory test` on both files must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~80 changed lines, mostly deletions. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/dot_layer.gd`
