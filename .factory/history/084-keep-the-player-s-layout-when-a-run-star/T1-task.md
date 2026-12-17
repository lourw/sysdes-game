## Goal
Make the run view show any layout in full, including components at negative or very large positions.

## Read first (only these; use the line ranges)
- `game/run/run_view.gd:19-46`: `_ready` and `start`
- `game/run/run_view.gd:67-101`: `_graph_edges` and `_spawn_nodes`; both use raw design positions
- `tests/game/test_run_view.gd:1-25`: helpers `_view()` and `_design()`, test style

## Do
- Add `static func fit_layout(bounds: Rect2, area: Rect2) -> Transform2D`. Scale is `minf(1.0, minf(area.size.x / bounds.size.x, area.size.y / bounds.size.y))`: uniform, and never enlarges. The origin maps `bounds.position` to `area.position`.
- In `start`, after `_spawn_nodes(design)`, compute the bounds of all design positions. Grow the far corner by (200, 160) so the component boxes fit too. Skip this when the design has no nodes.
- The area is the view's `size` minus margins: 20 px left, right and bottom, and 50 px on top for the HUD and speed buttons. If the area has no positive size, leave the transform alone.
- Apply the same position and scale to `$Nodes` and `$Dots`. Leave each node's own position and the edge coordinates as they are.

## Verify
- Add test `test_fit_layout_keeps_everything_in_the_area` in `tests/game/test_run_view.gd` with hand-computed numbers: bounds (-500, -200, 2000, 1000) in area (20, 50, 1000, 600) gives scale 0.5. The top-left corner maps to (20, 50) and the bottom-right corner to (1020, 550). Also assert that a layout smaller than the area keeps scale 1.
- Add test `test_nodes_and_dots_share_one_transform`: set `view.size` to (1280, 720), start a design with nodes at [-500, -200] and [3000, 1500], and assert `$Nodes` and `$Dots` have equal position and scale, with scale below 1.
- `factory test tests/game/test_run_view.gd` must pass, then the full gate

## Constraints
- Expected size: ~60 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere. Never create one node per dot.
- Don't touch: `sim/`, `addons/`, `game/run/dot_layer.gd`
