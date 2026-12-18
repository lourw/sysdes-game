Verdict: PASS

## AC check
- AC2: ✅ `tests/sim/test_debt.gd::test_first_negative_cash_fires_one_debt_event` runs the real Simulator and proves: exactly one `"debt"` incident across 20 ticks (assert_eq on debt_ticks.size(), line 42), on tick 1 — the first settle with cash < 0 — with `inc["tick"] == s.tick` and `penalty == 0.0` (lines 40-41); `was_in_debt` false at tick 0 and sticky true from tick 1 on (line 47); run does not stop — cash keeps burning at the hand-computed −350/600 $/tick (lines 49-53). Hand math verified against data: app S $50 (app_sim.gd:15) + db M $300 (db_sim.gd:11, no standby doubling) + client $0; no `business_model` key → base BusinessModel.earn returns 0.0 (business_models.gd:22), no CDN/queue → usage_charge 0. `test_staying_solvent_never_flags` proves the negative case. Tests are not tautological: dropping the `cash < 0` flag, the `_debt_recorded` gate, or the snap wiring each breaks an assertion.

## Runs
- `factory test tests/sim/test_debt.gd` PASS
- `factory test tests/sim/test_patch_deadline.gd` PASS (incident list unaffected; patch incidents still appended before the debt block)
- `factory gate --item 32 --task 2` PASS (lint + test)

## Notes (non-blocking)
- Packet's Verify prose said "burn $170 ⇒ cash < 0 on the first settle"; both numbers are wrong ($350 actual; 1.0 − 170/600 > 0). The builder used correct data-matched math and tested the stronger property (event on first negative tick, not literally settle #1). AC2 intent preserved.
- `sim/simulator.gd:30` `_was_in_debt` is a redundant mirror of `_econ.was_in_debt`, but the packet explicitly requested it.
- Scope clean: only economy.gd, simulator.gd, snapshot.gd + new test (+ .uid, committed); no game/, level, or revenue/conversion code touched; sim/ stays pure (lint passes); to_dict additions don't break the JSON round-trip/determinism tests.
