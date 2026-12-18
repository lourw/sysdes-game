Verdict: PASS

## AC check
- AC2: ✅ test_big_bang_switches_in_one_tick. Tick-1 snapshot rho = 400×0.7/600
  requires capacity 2×(300/0.7) — both instances flipped the same tick (one
  server alone gives rho ≈ 0.583, a dip would give 400/300; both fail the
  assert). `operations.is_empty()` proves done-in-start(); `action_log` size 1
  logged at tick 1. Tick 2: rho persists (effect permanent) and cash is
  exactly 3×100/600 burn — no deploy cost. Test is not tautological: removing
  the big_bang wiring leaves rho 400/600 and fails.

## Findings (FAIL only if at least one is blocking)
- none. Implementation matches the packet verbatim (20 lines + 2 simulator
  lines + 40-line test, within budget); no charge/cost calls; static types;
  sim/ purity covered by lint. Tick bookkeeping verified against
  simulator.gd: `_apply_actions()` runs after the prior step's `tick += 1`,
  so the [1, action] log entry is correct, and `op.start()` mutates μ before
  the forward loop, so the switch is visible in the same tick's snapshot.
  `.uid` files committed. No debug code, no class-name collision. Focused
  test PASS; `factory gate --item 25 --task 3` PASS (lint + full suite).
