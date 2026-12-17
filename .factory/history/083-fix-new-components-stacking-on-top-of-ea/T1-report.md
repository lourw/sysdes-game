Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: in `add_component`, set `node.position_offset = pos` instead of `node.position = pos` (GraphEdit positions GraphNode children from `position_offset`), and raised the vertical step in `pos` from 100.0 to 140.0 since an app node is 111 px tall. The same `pos` is still stored in the design.
- `tests/game/test_build_view.gd`: added regression test `test_new_components_do_not_overlap` at the end of the file.
## Tests
- `test_new_components_do_not_overlap` in `tests/game/test_build_view.gd`: adds client, lb, app and db, waits 3 process frames, asserts no two nodes' global rects intersect and that each node's `position_offset` equals the `[x, y]` position stored in `view.design.nodes[id]`. Confirmed it fails before the fix (all nodes stacked at (0,0)) and passes after.
- `factory test tests/game/test_build_view.gd`: PASS. `factory gate --item 83 --task 1`: PASS (lint, test).
## Follow-ups
- None. The `connection_request` handler was out of scope per the packet.
