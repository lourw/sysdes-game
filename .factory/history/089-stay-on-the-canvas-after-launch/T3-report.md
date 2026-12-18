Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: `set_locked` no longer drops the graph's mouse input. It now sets `_graph.right_disconnects = not locked`, disables every `Button` child of the palette (skipping the Help Label), and calls `set_locked(locked)` on each ComponentNode on the canvas. The Design-mutating handlers keep their early returns; comment rewritten (the "drops the graph's mouse input" wording is gone).
- `game/build/component_node.gd`: `_minus`/`_plus` are now fields (assigned in `_add_count_row` instead of locals). Added `set_locked(locked: bool)`, which disables both on app nodes and does nothing on other types. `set_running` parents the "+ server" button to `CountRow` instead of the node and hides `-` and `+` while running, so the node adds no row and never covers the node 140 px below it.
- `tests/game/test_main_flow.gd`: the "+ server" lookup is now `CountRow/AddServer`.
- `tests/game/test_build_view.gd`: added `test_locked_canvas_still_moves_but_cannot_be_edited`.
## Tests
- `test_locked_canvas_still_moves_but_cannot_be_edited` in `tests/game/test_build_view.gd`: with client+app+db and `set_locked(true)`, asserts the palette `app` button and the app's `CountRow/Plus`/`Minus` are disabled, a real click on `Plus` (PlayerInput) leaves the count at 1, a real port-to-port drag adds no edge and draws no wire, a real title-bar drag still moves the node, and the graph's `mouse_filter` is still `MOUSE_FILTER_STOP`; after `set_locked(false)` both buttons are enabled again. Verified failing (6 asserts) before the implementation.
- `factory test tests/game/test_build_view.gd` and `factory test tests/game/test_main_flow.gd` pass; full `factory gate --item 89 --task 3` passes (lint, test).
## Follow-ups
- Nodes drawn onto the canvas *after* a lock would not be locked (only children present at lock time get `set_locked`). Not reachable today: `add_component` returns early while locked, and the run/result states never add canvas nodes. If a later task restores a design during a lock it should re-apply the lock.
- Diff is 93 insertions / 18 deletions vs the ~70 estimate; the new test alone is 53 lines and the rest is doc comments. No scope added.
