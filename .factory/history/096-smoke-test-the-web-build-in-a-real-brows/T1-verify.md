Verdict: PASS

## AC check
- AC1: ✅ `test_reported_positions_work_with_a_real_mouse` drives a real mouse (push_input via PlayerInput) using only `report()` positions — add_app, add_db, both drags, launch — and asserts state "run"; it fails if any reported position, the visible/enabled filter, or the state field breaks, and its opening "build" assertion would fail if Smoke acted on its own. `test_smoke_mode_is_off_by_default` proves no Smoke child and `enabled() == false` without the flag. The main.gd change is fully inside `if Smoke.enabled():`. Smoke contains no input injection (grep: only port-count getters).
  ⚠️ sub-clauses untested: the `smoke: <json>` print-on-change (no output capture) and the 60-tick shortening (`main.gd:63` runs only when enabled(), unreachable under GUT). The packet's Verify section prescribed exactly the two delivered tests, so this is not a violation.

## Findings
- [nit] `game/main.gd:63`: `level["length"] = Smoke.LEVEL_TICKS` has no test — deleting the line breaks nothing, since `Smoke.enabled()` is always false in the GUT run. Acceptable per the packet, but a browser-side check should confirm a smoke run ends near tick 60.
- [nit] `game/smoke.gd:21`: `"smoke=1" in search` also matches `?xsmoke=1` or `?nosmoke=1`; parse the query instead.
- [nit] `game/smoke.gd:52`: `global_position + get_input_port_position(0)` does not scale the local port offset by GraphEdit zoom; positions drift if the browser test zooms (default 1.0 is fine).
- [nit] packet expected ~80 changed lines; diff is 139 + 2 uid lines, though all content maps to the packet spec (no scope creep).

No blocking issues: focused test and full gate (lint + test) pass.
