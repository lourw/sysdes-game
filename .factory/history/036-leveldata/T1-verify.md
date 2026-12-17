Verdict: PASS

## AC check
- AC1: ✅ `test_load_file_typed` loads the real `data/levels/sourdough_slice.json` via `Level.load_file` and asserts id/length/read_share/curve[0][1]/targets.p99_ms against the actual file contents; `test_defaults_from_minimal_dict` proves defaults (noise, forecast, palette, ticks_per_month==INF). Both fail if `from_dict`/`load_file` drops a key, mis-casts, or file reading breaks — not tautological. `factory test tests/sim/test_level.gd` PASS; `factory gate --item 36 --task 1` PASS (lint + test).

## Findings (FAIL only if at least one is blocking)
- [nit] `tests/sim/test_level.gd:8`: `assert_eq(lv.length, 600)` passes for float `600.0` in GDScript, so it doesn't prove int-vs-float on its own; the statically typed `var length: int` (sim/level.gd:14) makes the truncating assignment the real guarantee, so behavior is correct. Fix (optional): `assert_true(typeof(lv.length) == TYPE_INT)`.

## Notes (verified, no action)
- Diff is 82 lines / 4 files vs packet's ~75 / 3: the 4th is `tests/sim/test_level.gd.uid`, which matches repo convention (every test file in `tests/sim/` has a tracked `.uid`). Not scope creep.
- Doc citations real: `docs/03-simulation-model.md:30` is "## 2. Traffic"; `docs/05-mvp-scope.md:135` is the Level-data row listing client/business model/endpoints/curves/events/releases. `ticks_per_month` default `INF` mirrors `sim/simulator.gd:113`.
- No forbidden files touched; `simulator.gd:113` reads the same key shape. No error handling in `load_file` is per packet (T2's job). No leftover debug code.
