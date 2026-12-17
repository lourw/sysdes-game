Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: `BuildView` (Control) — palette VBox of four buttons (client/lb/app/db), GraphEdit, `var design: Design`; `add_component(type)` makes `app_1`-style ids from the design, updates the design and mirrors it as a `ComponentNode`; tracks selection and deletes via the node's delete button or GraphEdit's delete-selected request.
- `game/build/component_node.gd`: `ComponentNode` (GraphNode) — `setup(id, type)`; one left + one right port, client right-only, db left-only; named by id.
- `game/build/build_view.tscn`: full-rect layout, 140px palette on the left, GraphEdit filling the rest.
- `tests/game/test_build_view.gd`: the two packet tests.
- `.gitignore`: `build/` → `/build/` — the old rule (for the root `build/web/` export output) also swallowed the packet-mandated `game/build/` directory; anchoring to the root keeps the export ignored.
## Tests
- `test_palette_button_adds_component` in `tests/game/test_build_view.gd`: pressing the palette's "app" button adds exactly `app_1` of type `app` to the Design and a matching node on the canvas.
- `test_delete_removes_component` in `tests/game/test_build_view.gd`: selecting a node and firing the editor's delete-selected request removes it from the Design and the canvas.
## Follow-ups
- Godot 4.7 API notes (found by probing, cost iterations): GraphNode's delete-button signal is `delete_request` (not `close_request`); GraphEdit carries built-in child nodes, so canvas children must be filtered by type; `Control.push_input`/`push_unhandled_input` no longer exist, so the test drives `node_selected`/`delete_nodes_request` signals instead of synthesizing a Delete keypress.
- Wiring edges (`connection_request` → `design.add_edge`) and restoring the canvas from a saved Design are later tasks; `add_component` already stores node positions in the Design.
