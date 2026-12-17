Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: handle `connection_request` (call `design.add_edge`, call `GraphEdit.connect_node` only when it returns "", otherwise show the reason) and `disconnection_request` (remove from design + `disconnect_node`); set `right_disconnects`; added a bottom-anchored `Status` Label cleared 3s after a refusal via a one-shot Timer.
- `tests/game/test_build_view.gd`: added the two packet tests, emitting the GraphEdit signals directly.
## Tests
- `test_wiring_adds_edge` in `tests/game/test_build_view.gd`: dragging a wire appends the edge to the Design and draws exactly one connection on the canvas.
- `test_cycle_shows_reason_and_draws_no_wire` in `tests/game/test_build_view.gd`: a cycle-forming wire is refused (design keeps 1 edge, canvas draws 1 wire) and the "Status" label reads "Cycle".
## Follow-ups
- The Status label is code-created and overlays the bottom of the GraphEdit (keeps the change to 2 files); a dedicated bottom bar row in build_view.tscn would look cleaner if the owner wants it.
- No test for disconnection (packet named only the two wiring tests); `disconnection_request` is wired and covered by the same design calls.
- Godot 4.7 note: layout preset enums are `Control.PRESET_*` (not `LAYOUT_PRESET_*`); the bare global name is not declared in this build.
