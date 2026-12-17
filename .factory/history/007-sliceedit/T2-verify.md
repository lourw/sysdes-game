Verdict: PASS

## AC check
- AC2: ✅ `test_wiring_adds_edge` emits `connection_request` and asserts both `design.edges == [[from,to]]` and `get_connection_list().size() == 1`; `test_cycle_shows_reason_and_draws_no_wire` emits a cycle-creating request and asserts edges stays at 1, the connection list stays at 1 (no wire drawn), and `Status` label text is "Cycle". Neither test is tautological: connecting without calling `add_edge`, connecting on refusal, or omitting the status label each flips an assert. Focused run and `factory gate --item 7 --task 2` both pass (runner script fails on nonzero GUT exit, script errors, or zero tests, so PASS is real).

Reviewed `game/build/build_view.gd:90-110` against `sim/design.gd:25-44`: `add_edge` returns "" only after appending and cycle-checking, so "connect visually only when it returns ''" holds; `_show_status` restarts the 3.0s one-shot timer on each refusal and clears immediately on success; `right_disconnects = true` plus `disconnection_request` removing from both design and graph matches the packet. No sim/ changes, no debug leftovers, no scope creep.

## Findings
- [nit] `game/build/build_view.gd:100-103`: the disconnection path (right-click / drag-off) has no test; a regression swapping `remove_edge` args or dropping the design-side removal would pass the gate. Packet's Verify listed only the two wiring tests, so not blocking.
- [nit] Diff is ~60 added lines across the 2 files vs the packet's ~50 budget; content is all on-packet.
