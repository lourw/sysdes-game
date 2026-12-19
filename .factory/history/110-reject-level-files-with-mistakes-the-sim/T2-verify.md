Verdict: PASS

## AC check
- AC2: ✅ `test_unknown_field` (tests/sim/test_level_validator.gd:80): `tiks_per_month` yields exactly one error naming it and "unknown field"; `_note` yields none. Non-tautological: deleting the loop in sim/level_validator.gd:72-75 makes the first assert fail; dropping the `_` exclusion fails the second. Focused test PASS, full gate PASS (lint + test).

## Coverage audit (FIELDS vs. reality)
- All 17 `Level` fields (sim/level.gd:13-30) present in FIELDS.
- Every `level.get(`/`_level.get(` key in sim/ is covered: patches, skew (cache_sim.gd:22), timeout (client_sim.gd:17), cache_fill_rate (cache_sim.gd:27), bonus_event (scorer.gd:53), and `_CLIENT_KEY` = "cli"+"ent" (simulator.gd:7) → "client".
- Shipped data/levels/sourdough_slice.json top-level keys are a subset of FIELDS — no false rejection of real levels; `test_valid_file_has_no_errors` still passes.
- Ticket-comment present (sim/level_validator.gd:17-19); `_`-prefixed note keys allowed; diff scope ≈32 lines, within packet budget.

## Findings
- [nit] `sim/level_validator.gd:72`: `for key: String in data.keys()` raises a runtime type error if a caller ever passes a Dictionary with a non-String key (JSON input can't produce one, so no reachable failure today). Scenario: hypothetical non-JSON caller passing `{1: "x"}` → crash instead of a validation error. Fix: iterate untyped and `str(key)` it.
