## Goal
The first tick whose settle leaves cash below zero records exactly one "debt" incident, and the run carries a flag saying it has been in debt (AC2). Going into debt does NOT end the run.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:305-307` (§7b end: debt allowed mid-run, first entry triggers boss + ★★ cap) and `:308-320` (§8 settle order).
- `docs/02-core-loop.md:93-97` (stars: ★★★ requires "never in debt").
- `sim/economy.gd:1-20` (`Economy.settle`, where cash crosses zero).
- `sim/simulator.gd:24-28` (ledger/patch state vars; add the cross-tick debt flag here), `:505-514` (patch incident append + settle + `snap.cash` — append the debt record in the same region, AFTER settle).
- `sim/snapshot.gd` (whole): add `was_in_debt` var + to_dict entry.
- `tests/sim/test_patch_deadline.gd:1-44`: incident-record assertions to copy; `tests/sim/test_economy.gd:5-14`: Economy unit style.

## Do
- `sim/economy.gd`: add `var was_in_debt: bool = false` (comment: run has been in debt, docs/03 §7b) and at the end of `settle`: `if cash < 0.0: was_in_debt = true` (sticky, never reset).
- `sim/simulator.gd`: add `var _debt_recorded: bool = false` near line 28. After `_econ.settle(...)` (513) and before `snap.cash = _econ.cash` (514):
  if `_econ.was_in_debt and not _debt_recorded:` set `_debt_recorded = true` and `snap.incidents.append({"name": "debt", "tick": snap.tick, "penalty": 0.0})`.
- `sim/simulator.gd`: `var _was_in_debt: bool = false`; where `snap.cash` is set, do `_was_in_debt = _econ.was_in_debt` and `snap.was_in_debt = _was_in_debt`, so every snapshot reports whether the run has EVER been in debt.
- `sim/snapshot.gd`: `var was_in_debt: bool = false` (comment: docs/03 §7b, caps stars) + `"was_in_debt": was_in_debt` in `to_dict()`.
- No doc change needed: behavior matches docs/03 §7b as written.

DECIDED: the event is one `{"name": "debt", "tick": <tick>, "penalty": 0.0}` record in `Snapshot.incidents` — same shape as patch incidents (docs/03 §7b names no chat system; popups are out of MVP scope).
DECIDED: the flag lives on `Snapshot.was_in_debt` (UI reads only snapshots); the ★★ cap itself is scoring's job.

## Verify
- New file `tests/sim/test_debt.gd` (client -> app S -> db M graph, copy `_graph()` from `tests/sim/test_patch_deadline.gd:16-25`):
  1. `test_first_negative_cash_fires_one_debt_event`: level `starting_cash` 1.0, `ticks_per_month` 600, monthly burn $170 ⇒ cash < 0 on the first settle. Step ~20 ticks. Assert: exactly one tick's `incidents` contains name `"debt"` (first tick); its `tick` equals that snapshot's tick and `penalty` is 0.0; no other tick has a `"debt"` record; `was_in_debt` is true from that tick on; cash keeps decreasing over later ticks (run does not stop).
  2. `test_staying_solvent_never_flags`: same graph, `starting_cash` 1000.0, step 20 ticks; every snapshot has no `"debt"` incident and `was_in_debt == false`.
- `factory test tests/sim/test_debt.gd`, then `factory test tests/sim/test_patch_deadline.gd` (incident list must still behave), then `factory gate`.

## Constraints
- Expected size: ~40 changed lines across 4 files + new test. If much bigger, stop and report.
- `sim/` stays pure RefCounted; static types everywhere; no new randomness.
- Godot writes a `.uid` next to new scripts — commit `tests/sim/test_debt.gd.uid` too.
- Don't touch: `sim/business_models.gd`, `game/`, `sim/level*.gd`, the revenue/conversion code (T1).

## Out of scope
- Star scoring / enforcing the ★★ cap (scoring task).
- Chat/boss popups, game-over on debt, SLA penalties, interest on debt.
- Recovery events when cash returns above zero (flag is sticky by design).
