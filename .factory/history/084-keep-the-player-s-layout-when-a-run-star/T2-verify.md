Verdict: PASS

## AC check
- AC1: ✅ `test_moving_a_component_updates_the_design` (tests/game/test_build_view.gd:105) performs a real title-bar drag via `PlayerInput.drag`, asserts `position_offset` changed (`assert_ne`, guarding against a vacuous pass), then asserts `design.nodes[id]["position"]` equals it. `grep` confirms the only writer of the design position after creation is the new `_on_node_moved` (game/build/build_view.gd:136), so removing the connect at line 60 leaves the design at its creation-time value while `position_offset` moves — the final assert fails. Regression value proven. `factory test tests/game/test_build_view.gd` PASS; `factory gate --item 84 --task 2` PASS (lint, test).

## Packet/constraint compliance
- Connect uses `.bind(node)` next to `count_changed.connect` (line 60), same style; handler placed after `_on_count_changed`, guarded by `design.nodes.has`, emits no `design_changed` — as instructed.
- `ComponentNode` defines only `count_changed`/`add_server_pressed`, so `position_offset_changed` is the inherited Control signal; the focused run proves it exists and carries no args (bind arity matches).
- Grab point matches `tests/game/test_player_input.gd:101`. Player actions only; no signals emitted in place of input.
- Diff: 2 files, +21 lines (~25 budget). No touches to `sim/`, `addons/`, `game/run/`. Static types used; no leftover debug code.
- Stale-write safety: `has()` guard covers queue_freed nodes during `reset_canvas`/delete; run lock drops graph mouse input so no drags occur mid-run.

## Findings
- none
