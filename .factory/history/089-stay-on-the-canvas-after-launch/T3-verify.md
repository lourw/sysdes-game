Verdict: PASS

## AC check
- AC2: ✅ (deletion clause guarded but untested — see nit)
  - Palette disabled while locked: test_locked_canvas_still_moves_but_cannot_be_edited asserts `Layout/Palette/app` disabled; real click via PlayerInput.click_control is inert, so a missing disable loop fails the test.
  - App - / + disabled: same test asserts CountRow/Plus and CountRow/Minus disabled and that clicking + leaves design count at 1 (real mouse events; a disabled Godot Button never emits pressed, so the assertion is meaningful, not tautological).
  - Wiring does nothing: real port-to-port drag in the locked test leaves design.edges and get_connection_list() empty; test_main_flow:121-123 repeats the guard end-to-end during a live run.
  - Deleting does nothing: `_delete` returns early when `_locked` (game/build/build_view.gd:198), covering both the Delete key (`_on_delete_nodes_request`) and the X (`delete_request`); `right_disconnects = not locked` also cuts the disconnect gesture. Correct by inspection; no test performs a locked delete (see nit).
  - Panning/zooming/moving still work: title-bar drag with real events moves the node while locked, and `graph.mouse_filter == MOUSE_FILTER_STOP` is asserted — both fail under the old mouse_filter=IGNORE implementation. Lock holds through the result phase: `_set_state("result")` passes `next != "build"` (game/main.gd:125).

## Findings (FAIL only if at least one is blocking)
- [nit] `game/build/build_view.gd:198`: the locked-delete clause of AC2 has no test; deleting the `if _locked: return` guard would pass the whole suite. Scenario: future refactor drops the guard, player hits Delete during a result and removes a node from the live design. Fix: extend the locked test to select a node and press Delete (PlayerInput.press_key), asserting the design keeps the node.

Verified: tests/game/test_build_view.gd PASS, tests/game/test_main_flow.gd PASS, gate (lint+test) PASS. Diff is 4 files, +93/-18, matching the packet's ~70-line estimate; no debug code; run-view widgets (not _graph children) correctly keep AddServer enabled while -/+ hide via set_running.
