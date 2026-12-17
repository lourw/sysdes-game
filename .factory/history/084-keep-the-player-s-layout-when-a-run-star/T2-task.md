## Goal
The design must always hold each component's current canvas position, because the run view draws from it.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:47-60`: `add_component`
- `game/build/build_view.gd:125-128`: `_on_count_changed`, the pattern to copy for updating the design
- `tests/game/test_build_view.gd:1-25`: helpers (`_view`, `_canvas`, `_canvas_ids`) and test style
- `tests/game/test_build_view.gd:52-69`: `test_dragging_between_ports_draws_a_wire`, the PlayerInput.drag idiom (await 3 frames after setup, drag, await frames)
- `tests/helpers/player_input.gd`: the `click`/`drag` helper API

## Do
- First add the regression test below and see it fail.
- In `add_component`, connect the node's `position_offset_changed` signal (inherited from Control; ComponentNode does not define it) to a new `_on_node_moved(node: ComponentNode)`, using `.bind(node)` — same place and style as the existing `node.count_changed.connect(_on_count_changed)` at line 59.
- `_on_node_moved` writes `[node.position_offset.x, node.position_offset.y]` to `design.nodes[node.comp_id]["position"]` when the design has that id. Place it after `_on_count_changed`. It must not emit `design_changed`.

## Verify
- Add test `test_moving_a_component_updates_the_design` in `tests/game/test_build_view.gd`: add a db, await 3 frames, drag it by its title bar with `PlayerInput.drag` by about (300, 100) (grab point `node.global_position + Vector2(30.0, 10.0)`, as in `tests/game/test_player_input.gd:101`), and await 2 frames. Assert that its `position_offset` changed and that its design position equals it.
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~25 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`
