Verdict: PASS

## AC check
- AC3: ✅ `test_instance_count_updates_design_and_stops_at_one` presses the real
  `CountRow/Plus`/`CountRow/Minus` buttons, asserts `design.nodes[id]["count"]`
  goes 1→3 (proves button → `_on_step` → `count_changed` → BuildView → design),
  stays at 1 after 5 minus presses (lower bound), caps at 20 after 25 plus
  presses (upper bound), and checks the label text. Breaking the clamp, the
  signal wiring, or the design write fails the test — not tautological.
  Focused run: PASS. Gate (lint + test): PASS.

## Packet conformance
- `- N +` row only on `type == "app"` (component_node.gd:27), signal
  `count_changed(id, count)` emitted with `comp_id`, BuildView writes to
  `design.nodes[id]["count"]` guarded by `has(id)` (build_view.gd:92-94),
  MIN 1 / MAX 20. No sim/ changes, static types used, no debug leftovers.

## Findings
- [nit] `game/build/component_node.gd:59-66`: `_on_step` clamps and then calls
  `set_count`, which clamps again. Harmless duplication; drop one.
- [nit] `game/build/component_node.gd:32`: public `set_count` is never fed from
  the design, so a node restored from a saved design with count > 1 would show
  1 until the next press. Out of this slice's Do list (no load path yet), but
  worth wiring when design loading lands.
- [nit] Implementation is ~50 lines vs the packet's ~40, though all of it is
  within the Do list — no functional scope creep.

VERDICT: PASS
TASK: T3
BLOCKING: 0
TOP: none
