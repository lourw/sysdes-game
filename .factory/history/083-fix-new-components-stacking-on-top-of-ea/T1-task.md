## Goal
New components must not overlap. GraphEdit positions its GraphNode children from `position_offset`, so setting `position` has no lasting effect.

## Read first (only these; use the line ranges)
- `game/build/build_view.gd:47-60`: `add_component`
- `tests/game/test_build_view.gd:1-44`: helpers `_view()` and `_canvas()`, test style

## Do
- First add the regression test below and see it fail.
- In `add_component`, set `node.position_offset = pos` instead of `node.position = pos`.
- Raise the vertical step in `pos` from 100.0 to 140.0, because an app node is 111 px tall. Keep storing the same `pos` in the design.

## Verify
- Add test `test_new_components_do_not_overlap` in `tests/game/test_build_view.gd`, at the end of the file:
  - Add client, lb, app and db with `view.add_component`, then `await wait_process_frames(3)`.
  - For every pair of nodes, assert `a.get_global_rect().intersects(b.get_global_rect())` is false.
  - For every node, assert `position_offset` equals the `position` in `view.design.nodes[id]` (an `[x, y]` array).
- `factory test tests/game/test_build_view.gd` must pass, then the full gate

## Constraints
- Expected size: ~30 changed lines across 2 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/run_view.gd`

## Out of scope
- The `connection_request` handler (separate ticket)
