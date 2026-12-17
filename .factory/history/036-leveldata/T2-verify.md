Verdict: PASS

## AC check
- AC2 (missing field / unknown component / bad endpoint report file and field): ✅
  - `test_missing_field_names_file_and_field`: erases `curve`, asserts exactly 1 error containing both the passed path (`level.json`) and `curve`. Would fail if `_err` (sim/level_validator.gd:185) dropped path or field.
  - `test_unknown_component`: `palette=["client","quantum"]` → 1 error containing `palette` and `quantum` (sim/level_validator.gd:45-47).
  - `test_bad_endpoint`: missing `name` → error naming `endpoints[0]`; `share:4.0` → error naming `share` (sim/level_validator.gd:108-116).
  - Extra AC-adjacent tests (`forecast`, `length`) also pass. `factory test tests/sim/test_level_validator.gd` → PASS; `factory gate --item 36 --task 2` → PASS (lint, test).

Constraints verified: RefCounted + statics only, no FileAccess in sim/level_validator.gd (lint passes); error format `"<path>: <field>: <problem>"`; FORECASTS matches docs/03-simulation-model.md:91, COMPONENTS matches sim/simulator.gd types and the packet; no endpoint share-sum check; commit touches only the 4 expected files (`sim/level_validator.gd.uid` included); forbidden files untouched.

## Findings
- [nit] `tests/sim/test_level_validator.gd`: "collect all errors, never stop at the first" (packet API contract) is unproven — every test injects exactly one fault and asserts `size()==1`, so an implementation that returned after the first error would still pass all six tests. Scenario: a regression adding an early `return errs` in `validate()` survives the suite. Fix: add one dict with two simultaneous faults (e.g. erase `curve` + `forecast="crystal"`) asserting `size()==2`. Packet's Verify list didn't require it, so non-blocking.
- [nit] `sim/level_validator.gd`: 253 insertions vs the packet's ~80-line estimate (~3x, 4 files). All excess is per-field type/range messages for fields the packet itself enumerated — no behavior beyond scope — but it tripped the packet's "if much bigger, stop and report" threshold; flagging for the owner.

No blocking issues. Tests are non-tautological (real shipped level JSON as baseline, concrete string assertions), no leftover debug code.
