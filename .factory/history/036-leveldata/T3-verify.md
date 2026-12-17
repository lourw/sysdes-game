Verdict: PASS

## AC check
- AC3: ✅ `tests/sim/test_levels_valid.gd` enumerates `res://data/levels` via DirAccess, filters `*.json`, and asserts `LevelValidator.validate(data, path)` returns no errors per file (`test_every_level_file_validates`), plus `Level.load_file` yields non-empty id, length > 0, non-empty curve (`test_every_level_file_loads_typed`). Both pass under `factory test tests/sim/test_levels_valid.gd`. Not tautological: `sim/level_validator.gd:17-54` is a real checker (missing/typed/out-of-range fields each append errors), so corrupting any level JSON would flip `assert_true(errors.is_empty(), ...)` to fail. Empty-dir case fails via `assert_false(paths.is_empty(), ...)` without crashing.

## Evidence
- `factory test tests/sim/test_levels_valid.gd` → PASS.
- `factory test tests/sim/test_slice_level.gd` → PASS unchanged (migration backward compatible).
- `factory gate --item 36 --task 3` → PASS (lint + test).
- `git show --stat`: only `data/levels/sourdough_slice.json`, the new test, and its `.uid`. No `sim/`, `game/`, or existing-test edits.
- Migration: all pre-existing keys/values preserved (only structural comma appended after `targets`); new fields match packet exactly — client, business_model `subscription`, forecast `full` (in validator FORECASTS), palette ⊆ COMPONENTS, two endpoints 0.9+0.1 mirroring `read_share`, empty events/releases. Tabs kept; valid JSON.

## Findings
- [nit] `tests/sim/test_levels_valid.gd:13`: filter is `f.ends_with(".json")` only; packet also said skip hidden files. A hypothetical `.foo.json` would be validated. No hidden files exist today, so behavior is currently identical. Fix (optional): also skip `f.begins_with(".")`.

Non-blocking observation (pre-existing T1 code, out of scope): `sim/level.gd:58-59` `load_file` dereferences a null FileAccess if the path is unreadable; the test only enumerates existing files so it cannot trigger here.
