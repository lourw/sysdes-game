Verdict: PASS

## AC check
- AC1: ✅ `test_canary_steps_5_25_100` pins every stage: phase canary_5 at tick 1 with rho = 280/429 (capacity blend at w=0.05), phase canary_25 at tick 66 with rho = 56/93, landed at tick 131 with rho = 7/15 (big-bang's landed value). Breaking a blend weight, a stage boundary (booting == [130] then [65]), or the landing math fails a literal-fraction assert. Not tautological: expected values are hand-computed spec formulas plus literal fractions, never re-computed from the implementation.

## Verification run
- `factory test tests/sim/test_canary_deploy.gd`: PASS
- `factory gate --item 27 --task 1`: PASS (lint, test)

## Notes (non-blocking)
- Deviation from packet text: packet said name the setter `set_mu`, code uses `set_mu_value`. Forced and correct: `tests/sim/test_simulator.gd:200` bans the substring `_mu(` in simulator.gd, and `set_mu(` contains it. Documented in the docstring at sim/simulator.gd:150.
- Timeline hand-checked against sim/simulator.gd:184-196: `_advance_operations` runs with `sim.tick` equal to the snapshot tick, so `_due = 66/131` produces exactly the asserted tick-1/66/131 transitions; done ops drop before `boot_remaining` is read, matching `operations.is_empty()` at tick 131.
- Bit-identical landing holds: `set_mu_value(_mu_old)` then `apply_release` (`model.mu *= mult`) is the same fp op sequence big-bang performs.
- Purity/determinism: canary.gd is RefCounted-only (extends Operation), no RNG, static types throughout; lint (sim/ purity) green. `.uid` files committed for both new scripts.
- Scope: no halt/rollback, no game/ changes, ~130 lines vs packet's ~105 (comment-heavy but all in-packet). No leftover debug code.
