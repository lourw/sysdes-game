## Goal
`set_locked(true)` must block every design edit but leave panning, zooming and moving nodes working. An app node must also stay short enough during a run not to cover the node 140 px below it.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:144-151` (`set_locked`): drops all graph mouse input today
- `game/build/component_node.gd:59-97`: `set_running`, `set_count`, `_add_count_row`
- `tests/game/test_main_flow.gd:113-138` (`test_add_server_queues_action_and_shows_countdown`): looks up `AddServer` at :125
- `tests/game/test_build_view.gd:1-25`: helpers (PlayerInput is already preloaded at :5)

## Do
- In `BuildView.set_locked` (`game/build/build_view.gd:147`): stop changing `_graph.mouse_filter`. Set `_graph.right_disconnects = not locked`. Set `disabled = locked` on palette children that are a `Button` (the palette also holds the Help Label). Call `set_locked(locked)` on each ComponentNode on the canvas. The handlers already return early when locked; keep that. Update the comment above `set_locked` (the "drops the graph's mouse input" wording goes away).
- In ComponentNode, keep `_minus` and `_plus` as fields (`_add_count_row` builds them locally today). Add `func set_locked(locked: bool) -> void`, which disables both on app nodes and does nothing on other types.
- In `set_running`, parent the "+ server" button to `CountRow` instead of the node itself, and hide `-` and `+` while running, so it adds no extra row.
- Update the existing test's lookup to `CountRow/AddServer` (`tests/game/test_main_flow.gd:125`).

## Verify
- Add test `test_locked_canvas_still_moves_but_cannot_be_edited` in `tests/game/test_build_view.gd`: add a client, app and db, then `set_locked(true)`. Assert the palette `app` button and the app's `CountRow/Plus` are disabled, clicking Plus leaves the count alone, dragging between two ports adds no edge, dragging a node's title bar still moves it, and the graph's `mouse_filter` is still `MOUSE_FILTER_STOP`. After `set_locked(false)`, both buttons are enabled again.
- `factory test tests/game/test_build_view.gd` and `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~70 changed lines across 4 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`
