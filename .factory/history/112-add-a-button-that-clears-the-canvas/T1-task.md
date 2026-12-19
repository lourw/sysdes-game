## Goal
One method returns the canvas and the Design to the starting state. The button comes in T2.

## Read first (only these)
- `game/build/build_view.gd` (`add_component`, `_draw_component`, `show_design`, `component`, `_delete`): how the canvas mirrors the Design
- `tests/game/test_build_view.gd:1-60`: test style to copy

## Do
- Add `clear_canvas() -> void` to BuildView:
  - return at once when `_locked`
  - set `_selected = null`
  - call `_graph.clear_connections()`
  - for each ComponentNode child of `_graph`: `_graph.remove_child(child)`, then `child.queue_free()`. Removing it first matters: a queued node keeps its name until the frame ends, so the new `client_1` would be renamed and `component("client_1")` would return the dying node.
  - set `design = Design.new()`
  - call `add_component("client")`, which draws the client and emits `design_changed`

## Verify
- Add test `test_clear_canvas_leaves_a_fresh_client` in `tests/game/test_build_view.gd`: add client, app and db, wire both edges, call `clear_canvas()`. With no frame wait, assert the design has exactly the node `client_1` and no edges, the graph has no connections and exactly one ComponentNode child, and `component("client_1")` is not queued for deletion.
- In the same file, add test `test_clear_canvas_does_nothing_while_locked`: after `set_locked(true)`, `clear_canvas()` leaves the nodes and edges unchanged.
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Expected size: ~55 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types. Don't touch: `sim/`, `game/main.gd`
