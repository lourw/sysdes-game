Verdict: PASS

## AC check
- AC1: ✅ `test_cached_mass_skew_1` hand-computes cached popularity mass from the Zipf weights (1.5/H16 for S, 2.083333/H16 for M); `test_cold_starts_and_warms` asserts warmth starts 0, rises to 0.1 after `warm(100.0)` (= fill_rate x in_rate x miss_fraction), and `hit_rate() == mass * warmth` at warmth 0/0.1/1.0 with cap at 1.0. Any break of the multiply, the cold start, or the warming increment fails an assertion. `test_crash_resets_warmth` proves the thundering-herd reset and the no-rewarm-while-crashed rule.

## Evidence
- `factory test tests/sim/test_cache.gd` → PASS; `factory gate --item 16 --task 1` → lint + test PASS.
- Wiring: registry `TYPES["cache"]` and `ACCEPTS["cache"] = ["read"]` present; `PRIORITY` untouched (router.gd:7-13), per packet.
- `warm()` correctness read-checked: GDScript evaluates the RHS (incl. `miss_fraction()`) before assignment, so the tick-start warmth is used, as the packet requires.
- Docs line added after §9 table (docs/03:340) with the placeholder fill_rate.
- Scope: only the 5 packet files + the two Godot-generated `.uid` files. Forbidden files (simulator.gd, app_sim.gd, game/, addons/) untouched. `sim/` purity holds (RefCounted via ComponentSim, no Node/randf).
- The `test_router.gd` change (+1/-1) is a necessary adaptation: the old "unknown type" probe used `"cache"`, which is no longer unknown; it now probes `"quantum"`, preserving the test's intent.

## Findings
- [nit] `sim/components/cache_sim.gd:52`: the `* miss_fraction()` coupling in `warm()` is not pinned by any test — deleting it passes the whole suite (first warm tick runs at miss_fraction 1.0; the second tick is capped at 1.0). Scenario: future refactor drops the factor and a nearly-warm cache warms too fast; no test catches it. Code is correct today and AC1 as written is proven; a mid-warm tick with hand-computed value would close the gap.

No blocking findings.
