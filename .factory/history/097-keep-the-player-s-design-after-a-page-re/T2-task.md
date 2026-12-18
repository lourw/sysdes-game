## Goal
Let BuildView show an existing Design, with its nodes, positions, counts and wires.

## Read first (only these)
- `game/build/build_view.gd` (`add_component`, `_on_connection_request`): how nodes and wires are drawn today
- `game/build/component_node.gd` (`setup`, `set_count`)
- `tests/game/test_build_view.gd` (`_view`, `_canvas`, `test_wiring_adds_edge`): helpers and test style

## Do
- Move the part of `add_component` that creates, connects and adds the ComponentNode into `_draw_component(id: String) -> void`. It takes type, position and count from `design.nodes[id]`, calls `set_count` after `setup`, and sets `position_offset`. Keep every signal connection that is there now, including the one that stores moves. `add_component` calls it and behaves as before.
- Add `func show_design(saved: Design) -> void`, meant for an empty canvas. It sets `design = saved`, draws each node, calls `_graph.connect_node(from, 0, to, 0)` for each edge, then emits `design_changed` once.

## Verify
- Add test `test_show_design_draws_nodes_counts_and_wires` in `tests/game/test_build_view.gd`: show a design with a client and an app (count 3, position [310.0, 90.0]) joined by an edge. Assert the canvas ids, the app's `position_offset`, "3" in `CountRow/Count`, and one entry in `get_connection_list()`. Then `add_component("app")` returns `app_2`.
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Expected size: ~55 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/main.gd`, `game/run/`
