Verdict: PASS

## AC check
- AC1: ✅ `test_sim_samples_200_tracers` (tests/sim/test_tracers.gd:105) drives the real
  `Simulator.step()` and asserts 200 totals, 200 endpoint tags, `tracer_visits["client"]==200`,
  `app0+app1==200` with each in [75,125] (~3.5σ band on a 50/50 LB split, fixed seed).
  Removing the sample call or passing wrong weights/edges fails it. Focused run: PASS.
- Packet wiring: `Tracers.sample(...)` right after `_backward_pass` (sim/simulator.gd:145),
  three fields stored; `_tracer_rng` seeded `rng_seed ^ 0x54524143` (sim/simulator.gd:30), a
  separate RNG object from Traffic's. Snapshot fields added, `to_dict()` untouched. `_p99()`
  untouched. Tests 2 and 3 present as specified. No global `randf/randi/randomize` in `sim/`
  (grep clean); `game/` untouched. `factory gate --item 21 --task 4` PASS (lint, test);
  test_perf.gd re-run fresh: PASS.

## Findings
- [nit] `sim/tracers.gd:23-41,110-135`: refactor of `_walk` into per-tick precomputed
  tables (base/waits/dests/cums) was not in the packet's Do list; non-test diff is +55/-21
  vs the ~45 estimate. Scenario: none — I compared old vs new draw-by-draw: same sequence
  (endpoint tag, then per-hop wait-exp then branch draw), `cum[last]==wsum` via identical
  addition order, zero-weight fan-out dead-end preserved; T1's four behavioral tests still
  pass. Justified because T4 is the first time test_perf's 1 ms/tick guard covers 200
  tracer samples. Mentioning only because the packet said to report size drift.
- [nit] `tests/sim/test_tracers.gd:134`: `test_tracers_do_not_move_other_numbers` checks
  tick-0 numbers only, but the tracer draws happen at the end of the tick, after every other
  draw. Scenario: pass `_rng` (or Traffic's rng) instead of `_tracer_rng` → tick-0 metrics
  are still identical, so this test cannot catch stream sharing despite its comment.
  A tick-1 comparison would. Non-blocking: packet prescribed this exact test, and the
  constraint holds by inspection (distinct RNG object, XOR'd seed).

No blocking issues: AC1 is proven by a wiring-level test, all three prescribed tests exist
and pass, gate is green, no leftover debug code.
