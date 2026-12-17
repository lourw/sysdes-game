Verdict: PASS

## AC check
- AC1: ✅ `test_slice_tick_under_1ms` (tests/sim/test_perf.gd:10) runs 600 `sim.step()` ticks headless on the sourdough slice (level JSON + the passing `_design(3)` config from test_slice_level.gd), measures with `Time.get_ticks_usec()` per the packet, prints the mean (log: "mean slice tick: 33.4 us (budget 1000 us)"), and asserts < 1000 µs. Not tautological: an assert_lt on a real measurement fails if a tick regresses past 1 ms; 30x headroom means no flake risk. `factory test tests/sim/test_perf.gd` passes; `factory gate --item 10 --task 1` passes lint + full suite.

## Findings (FAIL only if at least one is blocking)
- [nit] `tests/sim/test_perf.gd:22`: loop variable `t` is unused; `for _t in range(TICKS)` would say so. No behavior impact.
- [nit] `tests/sim/test_perf.gd:12-14`: if `FileAccess.open` returned null, `assert_not_null` records a failure but execution continues into `f.get_as_text()` on null (crash instead of clean fail). Same pattern as the existing `_level()` helper in test_slice_level.gd:10-12, and only triggers on a missing data file, so consistent and harmless in practice.

Notes: seeded RNG (12345), no global randf; sim/ untouched, purity lint passes; scope is exactly the packet's 1 file, 28 lines (the .uid is a Godot-generated sidecar). No leftover debug code — the print is the packet-required output.
