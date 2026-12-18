Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: added three read-only methods for the run overlay — `component(id)` returns the ComponentNode with that name in `_graph` (null if absent), `canvas_rect()` returns `_graph.get_global_rect()`, and `wire_points(from_id, to_id)` returns the wire as drawn: each port position is mapped with `_graph.get_global_transform().affine_inverse() * node.get_global_transform() * port` (the node transform already carries zoom) and passed to `_graph.get_connection_line`.
- `tests/game/test_build_view.gd`: added `test_wire_points_match_the_drawn_wire`.
## Tests
- `test_wire_points_match_the_drawn_wire` in `tests/game/test_build_view.gd`: wires client to db by dragging between their ports with `PlayerInput.drag` (real mouse events), then moves db to (500, 120), sets zoom 1.5 and scroll_offset (40, 30), awaits 3 frames, and asserts the first, middle and last points of `wire_points` each sit on the drawn wire (`graph.get_closest_connection_at_point(point, 6.0)` is not empty). Proves the returned curve follows the drawn wire through pan, zoom and node moves.
## Follow-ups
- The packet said to type the `get_closest_connection_at_point` result loosely; this engine version returns a Dictionary (not Array), so the test types `nearest` as Dictionary and uses `is_empty()` — same assertion the packet asked for.
- `wire_points` returns an empty PackedVector2Array when either node is missing; the packet didn't dictate behavior for unknown ids. Callers (run overlay wiring, a later task) should only ask for drawn wires.
- Diff is 62 insertions vs the ~45-line estimate; the extra is doc comments. No scope added.
