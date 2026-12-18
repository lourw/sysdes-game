## Goal
The run overlay needs to find the player's nodes and know where each wire is drawn. Add three read-only methods to BuildView.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:24-104`: fields, `_ready`, `_process`, `add_component`
- `tests/game/test_build_view.gd:1-25`: helpers and test style
- `tests/game/test_build_view.gd:75-92`: `test_dragging_between_ports_draws_a_wire` — the pattern for wiring two nodes with `PlayerInput.drag`

## Do
- `func component(id: String) -> ComponentNode`: the node with that name in `_graph`.
- `func canvas_rect() -> Rect2`: `_graph.get_global_rect()`.
- `func wire_points(from_id: String, to_id: String) -> PackedVector2Array`: the wire as drawn now, relative to `canvas_rect().position`. Take `get_output_port_position(0)` and `get_input_port_position(0)`, map each with `_graph.get_global_transform().affine_inverse() * node.get_global_transform() * port`, and return `_graph.get_connection_line(from_point, to_point)`. The node transform already contains zoom, so don't multiply by zoom again.

## Verify
- Add test `test_wire_points_match_the_drawn_wire` in `tests/game/test_build_view.gd`: add a client and a db, wire them by dragging between their ports with the helper (as in `test_dragging_between_ports_draws_a_wire`), move the db to `position_offset` (500, 120), set `zoom` to 1.5 and `scroll_offset` to (40, 30), await 3 frames. For the first, middle and last of the points, assert `graph.get_closest_connection_at_point(point, 6.0)` is not empty.
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~45 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`
