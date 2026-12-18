Verdict: PASS

## AC check
- AC1: ✅ `test_show_design_draws_nodes_counts_and_wires` proves the canvas half (ids `["client_1","app_1"]`, `position_offset == (310,90)`, `CountRow/Count == "3"`, one entry in `get_connection_list()`). The Launch half: `show_design` emits `design_changed` exactly once (asserted via `assert_signal_emit_count`), and `game/main.gd:36` already connects that signal to `_on_design_changed`, which re-checks Launch — main.gd is untouched per constraints, so T2's contract is the emit and it is tested.

## Evidence
- Packet "Do" met: `_draw_component(id: String) -> void` reads type/position/count from `design.nodes[id]` (`game/build/build_view.gd:88-99`), `set_count` after `setup`, sets `position_offset`, and keeps all three signal connections from the parent commit (verified `git show 2f43df837f2f^`; old `add_component` had exactly delete_request/count_changed/position_offset_changed). `add_component` delegates and behaves as before — `set_count(1)` is idempotent since `Design.add_node` defaults count to 1 and the label initializes to "1".
- `show_design` (`game/build/build_view.gd:104-110`): sets `design = saved`, draws nodes, `connect_node(from,0,to,0)` per edge, emits `design_changed` once. No stray emits: signals connect after `set_count`/position are set, handlers don't emit, and GraphEdit's `connected` signal isn't wired in `_ready`.
- Tests are not tautological: dropping set_count, position, edge connect, the emit, or `design = saved` each fails a distinct assertion (`add_component("app") == "app_2"` specifically proves the design reference and `_next_id` collision scan).
- Constraints: 46 insertions / 3 deletions across 2 files (budget ~55); `sim/`, `addons/`, `game/main.gd`, `game/run/` untouched; static types used throughout; no debug code.
- `factory test tests/game/test_build_view.gd` → PASS. `factory gate --item 97 --task 2` → PASS (lint, test).

## Findings
- [nit] `game/build/build_view.gd:109`: a corrupted save with an edge naming a missing node (possible via `Design.from_dict`, `sim/design.gd:103-104`, which appends edges unvalidated) makes `_graph.connect_node` push a Godot error per bad edge — log noise, not a crash. Packet didn't ask for validation; consider a `design.nodes.has` guard when T3 wires loading.

VERDICT: PASS
TASK: T2
BLOCKING: 0
TOP: none
