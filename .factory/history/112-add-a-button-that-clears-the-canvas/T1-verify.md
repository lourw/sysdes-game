Verdict: PASS

## AC check
- AC1: ✅ `test_clear_canvas_leaves_a_fresh_client` asserts, with no frame wait, that the Design holds exactly `client_1` with no edges, the graph has zero connections and exactly one ComponentNode, and `component("client_1")` is live (not the dying namesake) — the packet's remove-before-queue_free subtlety is what makes the last assert pass and it fails without it (node would be renamed; `component()` would return the queued node). "Launch is disabled" rides on `add_component`'s `design_changed` (unlocked path always emits, build_view.gd:100-106, reached at :154) plus main's existing `_on_design_changed` disabling Launch with no client→db path (game/main.gd:119-120). The button click itself is T2.
- Locked guard: `test_clear_canvas_does_nothing_while_locked` fails if the `_locked` early-return is removed (Design would be reset). ✅

## Evidence
- `factory test tests/game/test_build_view.gd`: 16/16 passed, 91 asserts; both new tests listed as run in .factory/logs (not skipped).
- `factory gate --item 112 --task 1`: lint PASS, test PASS.
- Constraints: diff is 66 added lines across exactly the 2 allowed files (~55 estimate, not "much bigger"); `sim/` and `game/main.gd` untouched; no debug leftovers; implementation matches the packet step-for-step.

## Findings
- [nit] `tests/game/test_build_view.gd:391`: neither new test watches `design_changed`. AC1's "Launch is disabled" depends on the emit from `add_component` inside `clear_canvas`; it is structurally guaranteed and main's Launch logic is covered by test_main_flow, but a `watch_signals(view); assert_signal_emit_count(view, "design_changed", 1, ...)` in the fresh-client test (as done for `show_design` at :58-68) would pin the contract T2 relies on.

Run note: the 16 GUT orphan warnings on the fresh-client test are the queue_free'd nodes pending end-of-frame — inherent to the packet's "no frame wait" requirement, not a leak.
