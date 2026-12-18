Verdict: PASS

## AC check
- AC2: ✅ test_cycle_refused (tests/sim/test_config_queue.gd:40): queue_action returns "Cycle", action_log stays empty after step(), snapshot still has "app>db" and lacks "db>client". Removing validation fails both the reason and the action_log assertions — not tautological.

## Evidence
- All 6 packet-prescribed tests present and passing (`factory test tests/sim/test_config_queue.gd` → PASS); `factory gate --item 29 --task 1` → PASS (lint + full suite).
- Validation order matches packet exactly: strategy → node → remove_edges existence → _config_change_reason → set_config (sim/simulator.gd:58-81).
- `_config_change_reason(add_edges, remove_edges) -> String` exists with the packet signature, applies removals before additions on `duplicate_design()` so replacements validate and the live design is untouched (sim/simulator.gd:84-96).
- Refused actions return before `_pending.append` (sim/simulator.gd:51-54), so they never reach action_log — replay determinism holds.
- Non-config_deploy kinds return ""; test_other_kinds_return_empty covers add_app. run_view.gd:107 is a statement call, still compiles (full suite builds and passes).
- Accepted config_deploy is log-only: `_make_operation` returns null for unknown kinds; test_valid_rewire_accepted asserts operations.is_empty().
- Scope clean: diff is +52/-1 in sim/simulator.gd, +81 test, +1 .uid. game/, sim/design.gd, _make_operation untouched. No debug code. Static types used; sim/ purity lint passes.

## Findings
- [nit] tests/sim/test_config_queue.gd:27: no test asserts the live design is unchanged after queue_action, so a future regression where _config_change_reason mutated _design instead of the copy would slip through (cycle adds self-revert via add_edge's pop_back; the accepted test never checks edges). Code is currently correct. Fix: in test_valid_rewire_accepted, after queue_action assert the sim's design still has "app>db".
