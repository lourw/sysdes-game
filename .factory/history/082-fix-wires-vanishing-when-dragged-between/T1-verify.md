Verdict: PASS

## AC check
- AC1: ✅ `test_dragging_between_ports_draws_a_wire` (tests/game/test_build_view.gd:50) sits right after `test_wiring_adds_edge`, drags with real press/10-motion/release events via `push_input(event, true)` (position+global_position set on all, relative+button_mask on motions), awaits 2 frames, and asserts `design.edges == [[from_id, to_id]]` plus `get_connection_list().size() == 1`. No hand-emitted `connection_request`: the engine must fire it. With the old 5-param handler the engine's call would fail, no edge would exist, and both asserts would fail — a genuine regression test. `factory test tests/game/test_build_view.gd` PASS.
- AC2: ✅ All 12 `connection_request.emit` calls in tests/game/test_build_view.gd and tests/game/test_main_flow.gd now pass exactly Godot's 4 args (StringName, int, StringName, int); repo-wide `rg` finds no other emit or bind sites. `disconnection_request.emit` (test_main_flow.gd:66) untouched. `factory test tests/game/test_main_flow.gd` PASS.

## Findings
- [nit] game/build/build_view.gd:126: handler still ignores `from_port`/`to_port` (underscore-named params) — pre-existing behavior, correctly left unchanged per "change nothing else".

Scope: 3 files, +59/-13, matches ~60-line budget. `sim/`, `addons/`, `_on_disconnection_request` untouched (build_view.gd diff is the single signature line). Static types used throughout the new test. No leftover debug code. Full gate (lint + test): PASS.
