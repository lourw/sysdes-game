Status: done
Gate: PASS (lint, test)

## Changed
- `sim/simulator.gd`: added `error_rate_of(id)` and `set_error_rate(id, value)` next to `set_mu_value`, mirroring its doc-comment shape (Public: Operation calls it; names dodge the private-helper ban). Each touches `_sims[id].model.error_rate` only.
- `sim/operations/canary.gd`: added `var _err_old: float = 0.0`; `start` captures `_err_old = sim.error_rate_of(node)` before `_blend`; `_blend(sim, w)` now applies the same weighted old/new split as μ — `sim.set_error_rate(node, _err_old * (1.0 - w) + w * _release.error_rate)` (docs/03:300-301); `halt` restores `_err_old` next to the μ restore; at 100% `_err_old` is restored next to `_mu_old` before `sim.apply_release`, so the landed full rate is bit-exact (apply_to sets, not blends).
- `tests/sim/test_canary_deploy.gd`: added local `BAD_LEVEL` (flat rate 100 ≪ capacity), `_stack_with_db()` (client → app S → db M, db sink keeps unroutable traffic out of the error count), and the two packet tests.

## Tests
- `test_canary_bad_release_scales_with_stage` in `tests/sim/test_canary_deploy.gd`: AC1 — tick 0 clean (`app.error_rate ≈ 0`); 5% stage tick 1: `app.error_rate ≈ 0.02` (0.05 × 0.4), `app.errored ≈ 2.0`, headline `s.error_rate ≈ 0.02` — the 5% canary hurts 5% of the release's damage, not all of it; 25% stage tick 66: `≈ 0.1`; landed tick 131: `≈ 0.4`. All `assert_almost_eq(..., 0.0001)`.
- `test_halt_clears_canary_errors` in `tests/sim/test_canary_deploy.gd`: halting the 5% stage restores `app.error_rate ≈ 0.0` and `app.errored ≈ 0.0` the same tick; stays 0 for 5 more ticks (release never lands).
- Wrote both tests first and saw them fail (0.0 vs 0.02/2.0/0.1) before implementing.

## Follow-ups
- None beyond the packet's out-of-scope list: error blending by batch during a rolling deploy, and auto-halt at an error threshold (docs/02:130), remain later work.
- Deterministic: no new RNG draws; ~12 sim lines + ~45 test lines, within the packet's size budget.
