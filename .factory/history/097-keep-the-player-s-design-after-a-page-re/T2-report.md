Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: extracted the ComponentNode creation from `add_component` into `_draw_component(id)`, which reads type, count and position from `design.nodes[id]` (calls `set_count` after `setup`, sets `position_offset`, keeps all three signal connections including the move-storing one). Added `show_design(saved: Design)`: sets `design`, draws every node, connects each edge with `_graph.connect_node(from, 0, to, 0)`, emits `design_changed` once.
- `tests/game/test_build_view.gd`: added `test_show_design_draws_nodes_counts_and_wires`.
## Tests
- `test_show_design_draws_nodes_counts_and_wires` in `tests/game/test_build_view.gd`: restoring a design with client_1 and app_1 (count 3, position [310, 90]) plus an edge shows both ids on the canvas, app at its saved position with "3" in `CountRow/Count`, one entry in `get_connection_list()`, exactly one `design_changed` emit, and a subsequent `add_component("app")` returns `app_2`.
## Follow-ups
- Wiring `show_design` + `DesignStore.read()` into `game/main.gd` (load on start, save on change) is a later task; `main.gd` was off-limits here.
- `show_design` assumes an empty canvas as the packet states; it does not clear a dirty canvas first.
