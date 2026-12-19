Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: added `clear_canvas() -> void` — returns early when `_locked`, clears `_selected`, calls `_graph.clear_connections()`, removes each ComponentNode child from `_graph` before `queue_free()` (so the new `client_1` isn't renamed by the still-named dying node), replaces `design` with a fresh `Design.new()`, then `add_component("client")` which draws the client and emits `design_changed`.
- `tests/game/test_build_view.gd`: added the two tests named in the packet.
## Tests
- `test_clear_canvas_leaves_a_fresh_client` in `tests/game/test_build_view.gd`: with client+app+db wired in a chain, `clear_canvas()` leaves the Design with exactly node `client_1` and no edges, the graph with no connections and exactly one ComponentNode, and `component("client_1")` live (not queued for deletion) — all with no frame wait, so a renamed or resurrected node would fail.
- `test_clear_canvas_does_nothing_while_locked` in `tests/game/test_build_view.gd`: after `set_locked(true)`, `clear_canvas()` leaves both nodes, the edge, the canvas children and the drawn wire unchanged.
- Saw both fail before implementing (`Nonexistent function 'clear_canvas'`), then `factory test tests/game/test_build_view.gd` PASS and `factory gate --item 112 --task 1` PASS (lint, test).
## Follow-ups
- T2 adds the "Clear" toolbar button (with confirm) that calls `clear_canvas()`; its real-input test (real click through the confirmation) belongs there — `clear_canvas()` itself is not yet reachable by the player, so the packet's direct-call tests cover the method only.
- `clear_canvas()` deliberately ignores node positions of a restored design: the fresh client lands at the default (60, 40) via `add_component`, matching the starting state.
