Status: done
Gate: PASS (lint, test)
## Changed
- `sim/economy.gd`: added `var was_in_debt: bool = false` (sticky, docs/03 §7b); `settle()` now sets it whenever a settle leaves `cash < 0.0`, never reset.
- `sim/simulator.gd`: added `_debt_recorded` and `_was_in_debt` state vars; after `_econ.settle(...)` the first tick with `_econ.was_in_debt` appends exactly one `{"name": "debt", "tick": snap.tick, "penalty": 0.0}` to `snap.incidents`; `_was_in_debt` mirrors the ledger and every snapshot gets `snap.was_in_debt`.
- `sim/snapshot.gd`: added `var was_in_debt: bool = false` (docs/03 §7b, caps stars) + `"was_in_debt"` in `to_dict()`.
- `tests/sim/test_debt.gd` (new) + generated `tests/sim/test_debt.gd.uid`.
## Tests
- `test_first_negative_cash_fires_one_debt_event` in `tests/sim/test_debt.gd`: with $1 cash and the hand-computed $350/month burn (app S 50 + db M 300 over 600 ticks = 7/12/tick), tick 0 settles positive and tick 1 negative; proves exactly one "debt" incident overall, on tick 1, with `penalty` 0.0 and `tick` matching the snapshot, `was_in_debt` false before / sticky true from tick 1 on, and cash keeps burning at exactly −7/12/tick for 20 ticks (run does not stop).
- `test_staying_solvent_never_flags` in `tests/sim/test_debt.gd`: $1000 starting cash, 20 ticks, every snapshot positive, no "debt" incident, `was_in_debt == false`.
- `tests/sim/test_patch_deadline.gd` re-run: incident list still behaves (PASS).
- `factory gate --item 32 --task 2`: lint + full test suite PASS.
## Follow-ups
- None beyond scope; ★★ enforcement, boss/popup reactions and recovery events left to the scoring/UI tasks as the packet dictates.
