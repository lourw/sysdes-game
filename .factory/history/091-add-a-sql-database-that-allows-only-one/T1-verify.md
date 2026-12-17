Verdict: PASS

## AC check
- AC1: ✅ `test_second_primary_is_refused` (tests/sim/test_design.gd:79) is a real regression test: without the guard, `add_edge("app","db2")` returns "" and the assert at :86-87 fails. Covers refusal from both `app` and `app2` (a different app server), asserts the exact message, and `edges.size()==5` proves refused wires aren't stored (hand-verified: 2 from `_linear()` + lb→app2 + app→db + app2→db).
- AC2: ✅ Same test: `remove_node("db")` then `add_edge("app","db2")` returns ""; `remove_edge("app","db2")` then a fresh `db3` is accepted; shared primary (`app2→db` while `app→db` exists) is accepted.

## Findings
- [nit] `sim/design.gd:35`: `nodes[e[1]]["type"]` dereferences null if `edges` holds a dangling to_id. `from_dict` (sim/design.gd:97) appends saved edges without validating node existence, so hand-edited/corrupt save data with an edge to a missing node turns a later db wiring into a hard null-access error instead of a refusal. Pre-existing trust boundary; all in-app paths (add_edge validation, remove_node cascade) keep edges consistent. Fix (optional): skip edges whose `e[1]` is absent from `nodes`.

## Notes
- Guard is placed exactly as specified (after duplicate check, before append); it precedes the cycle check but cannot interfere since it returns before `edges.append`.
- Constraints hold: 31 changed lines across 2 files; `game/`, `addons/`, `sim/simulator.gd` untouched; sim/ stays pure RefCounted; static types consistent with the file. `game/build/build_view.gd:131` already surfaces the reason string, so no editor change needed, as the packet claimed.
- No regressions: no other test wires two distinct dbs; `factory test tests/sim/test_design.gd` PASS; `factory gate --item 91 --task 1` PASS (lint, test).
