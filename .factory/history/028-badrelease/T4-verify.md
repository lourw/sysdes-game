Verdict: PASS

## AC check
- AC1: ✅ `test_canary_bad_release_scales_with_stage` pins the blend at every
  stage: tick 1 `error_rate ≈ 0.02` (= 0.05 × 0.4), `errored ≈ 2.0` on a
  noise-free 100 req/tick curve (level `noise` defaults 0.0, sim/traffic.gd:15),
  headline `s.error_rate ≈ 0.02`; tick 66 ≈ 0.1 (25%); tick 131 ≈ 0.4. Falsifiable:
  dropping the `_blend` line gives 0.0 at tick 1; a compounding blend (current
  value instead of `_err_old`) gives 0.115 not 0.1 at tick 66; a wrong weight
  fails the 0.1/0.4 checks. `test_halt_clears_canary_errors` covers restore-on-halt
  (tick 2 rate/errored ≈ 0, stays 0 over 5 more ticks — release never lands);
  halt_deploy.gd delegates to `CanaryDeploy.halt`, so the restore applies.

## Findings
- [nit] `sim/operations/canary.gd:44`: the `set_error_rate(node, _err_old)`
  before `apply_release` is redundant for the final value (Release.apply_to
  *sets* `model.error_rate`, sim/release.gd:41), unlike the μ restore which is
  load-bearing. Harmless, matches the packet verbatim, and correct if apply_to
  ever becomes multiplicative; no failure scenario.

Notes: diff touches only the two allowed sim files + the test file (no
forbidden files, no docs/game); no RNG draws (errored = served × rate,
sim/node_model.gd:65); static types throughout; accessors mirror
`set_mu_value`'s shape and pass the private-helper-ban test; stage timing
(65 ticks) matches the pre-existing canary tests. `factory test
tests/sim/test_canary_deploy.gd` PASS; `factory gate --item 28 --task 4` PASS
(lint + test).
