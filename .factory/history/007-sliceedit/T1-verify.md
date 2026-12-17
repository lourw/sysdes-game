Verdict: PASS

## AC check
- AC1: ✅ `test_palette_button_adds_component` presses the real palette button from the real scene, asserts the design gained `app_1` (type `app`) AND the canvas mirrors it (`_canvas_ids` == design ids). Break either half (design update or node add) and the test fails. Verified passing via `factory test tests/game/test_build_view.gd` (4s).

## Test-harness integrity
- `scripts/test.sh` fails on missing file (confirmed: bogus path → FAIL), on `SCRIPT ERROR|Parse Error`, and when zero tests ran — so the PASS is real, not vacuous, and confirms the Godot 4.7 signal names used (`GraphNode.node_selected`, `delete_request`) exist at runtime.
- `factory gate --item 7 --task 1`: PASS (lint, test; cached for this commit, focused file re-run independently).
- `test_delete_removes_component` selects via `node_selected`, fires `delete_nodes_request`, awaits a frame, asserts removal from BOTH design and canvas — not tautological.

## Findings (FAIL only if at least one is blocking)
- [nit] `game/build/build_view.gd:31`: node placement is `40 + 100 * design.nodes.size()`. Scenario: add app, add db (y=140), delete app → next added component gets y=140 and lands exactly on the existing db. Cosmetic; consider a monotonically increasing counter instead of `design.nodes.size()`.
- Non-finding: the `.gitignore` change (`build/` → `/build/`) looks like scope creep but is required — the old unanchored pattern would have silently ignored the new `game/build/` directory. Justified, minimal.
- Ports (client right-only, db left-only via `set_slot`) match the packet; no test, but the packet's Verify section only asked for the two named tests.
- No leftover debug output; `sim/` untouched; Design stays source of truth (UI only calls `add_node`/`remove_node`).
