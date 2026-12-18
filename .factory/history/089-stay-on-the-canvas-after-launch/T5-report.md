Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/run_view.gd`: `start` is now `start(canvas: BuildView, level: Dictionary, rng_seed: int)`; stores `_canvas` and uses `canvas.design`. Deleted `_spawn_nodes` and `_node_widgets`. `start` connects `add_server_pressed` on each `canvas.component(id)` (guarded by `is_connected`, so relaunches don't double-queue) and puts the canvas's own nodes in run mode via a new `_set_nodes_running(true)`; the same helper is called with `false` when the run reaches its length. `_update_nodes` calls `show_metrics` on the canvas's own components.
- `game/run/run_view.tscn`: deleted the `Nodes` container; root gets `mouse_filter = 2` so the overlay never blocks the canvas (children like the speed buttons still receive input).
- `game/main.gd`: `_on_launch_pressed` passes `_build` to `_run.start`; `_set_state` no longer touches `_build.visible` and shows `_run` whenever the state isn't "build" (so run and result share the canvas).
- `game/main.tscn`: `Result` gets `mouse_filter = 2` so the full-screen result container doesn't block the canvas; the Panel's Retry still receives clicks.
- `docs/05-mvp-scope.md`: "Minimal run view" row now says the run happens on the build canvas.
- `tests/game/test_run_view.gd`: `_design()` replaced by `_canvas()`, which builds a real BuildView with a client and app wired by a real port-to-port drag (PlayerInput).
- `tests/game/test_main_flow.gd`: `test_run_ends_in_result` asserts `m._build.visible` is true during "run" and "result" and that every design component has a `Metrics` child at the end; `test_add_server_queues_action_and_shows_countdown` uses `m._build.component("app_1")` instead of `_node_widgets`.

## Tests
- `test_start_emits_snapshots_and_stops_at_length` / `test_speed_buttons_set_clock_speed` in `test_run_view.gd`: prove RunView runs against a real BuildView (wired by drag) with the new `start(canvas, level, seed)` signature. Failed before the change (parse error on the argument type); 2/2 pass after.
- `test_run_ends_in_result` in `test_main_flow.gd`: proves AC1 — canvas visible through run and result, metrics rendered on the player's own nodes.
- `test_add_server_queues_action_and_shows_countdown` in `test_main_flow.gd`: proves "+ server" lives on the player's own app node during the run and still queues `add_app` on the simulator.
- Focused runs: test_run_view 2/2, test_main_flow 6/6 (49 asserts); full gate PASS (lint, test).

## Follow-ups
- Dots still use design coordinates, not the drawn wires; T6 wires `canvas.wire_points`/`set_path` into the dot layer (expected per packet).
- `test_add_server_queues_action_and_shows_countdown` still presses "+ server" via `btn.pressed.emit()` (pre-existing pattern; the packet only asked for the node-lookup swap). A real-click version could replace it later.
- RunView's `Hud`/`Controls` children keep their default mouse filter, so they swallow clicks over their small rects at the top of the screen; the packet only called for the root and Result.
