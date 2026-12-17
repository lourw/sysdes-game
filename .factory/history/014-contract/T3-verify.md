Verdict: PASS

## AC check
- AC1: ✅ `test_simulator_has_no_type_checks` asserts simulator.gd contains none of `"client"/"lb"/"app"/"db"`, `SINKS`, `_mu(`, `_cost(`, `_base(` — reintroducing any type branch fails it. The 9 existing test_simulator.gd tests + 3 test_slice_level.gd tests pass unchanged (only the guard was added to tests/), proving the loop really drives ComponentSims with identical behavior. `factory test` both files: PASS; `factory gate --item 14 --task 3`: PASS (lint, test).

## Findings
- [nit] `sim/simulator.gd:50`: `var n: Dictionary = _design.nodes[id]` is now dead (unused after `_cost` removal). Scenario: GDScript UNUSED_VARIABLE warning on every build. Fix: delete the line.
- [nit] `tests/sim/test_simulator.gd:187`: if `FileAccess.get_file_as_string` ever fails, `src` is `""` and all eight `assert_false(contains(...))` pass vacuously. Fix: add `assert_true(src.length() > 0, "could not read simulator.gd")`.
- [nit] `sim/components/registry.gd:11` (pre-existing T1 mapping; this task forbade touching sim/components/): `replica` → DbSim now charges 150/300/600 $/mo where old `_cost` fallback returned 0.0; the "same tables today" comment is wrong for cost (mu/base do match). Unreachable today — no level or game/ UI places a replica — but worth correcting before replicas ship.

## Notes
- Manual table-by-table diff of the deleted `_mu`/`_cost`/`_base` vs ClientSim/LbSim/AppSim/DbSim + base fallback: all values match, incl. amp = `share + 3*(1-share)` applied only app→sink via `edge_multiplier`/`is_sink` (replica still a sink, as old SINKS).
- Scope honored: +18/−48 in simulator.gd, +10 test lines (~packet); `_boots`, `_pending`, `action_log`, economy math, snapshot shape untouched; header comment updated.
