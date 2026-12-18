Verdict: PASS

## AC check
- AC2: ✅ test_halt_at_5_percent_returns_to_old, test_halt_at_25_percent_returns_to_old, test_halt_after_done_is_log_only in tests/sim/test_canary_deploy.gd. Hand-computed rho (400/600 exact after halt, 280/429 / 56/93 before), operations.is_empty() proves both ops drop the same tick, tick-10 re-assert proves the release never lands. Cash assert (1000 − 11×100/600) proves the halt adds no charge. Tests are not tautological: dropping set_mu_value in halt() leaves rho at 280/429; dropping done=true leaves operations non-empty and flips the stage at tick 66.

## Findings (FAIL only if at least one is blocking)
- none blocking.

Verified: halt matches packet (canary.gd:54-61 restores _mu_old via the simulator's real API set_mu_value — packet's set_mu is shorthand, same call T1 uses). Lifecycle is race-safe: _apply_actions (sim/simulator.gd:50-57) runs before _advance_operations (sim/simulator.gd:164-186), which drops done ops before advance(), so a halt queued on a stage-boundary tick preempts the stage switch. HaltDeploy (sim/operations/halt_deploy.gd) is a one-tick op, log-only when no CanaryDeploy is live (test_halt_after_done_is_log_only covers, incl. action_log size 2). sim/ purity, static types, no RNG all hold; .uid committed; docs/03:300 Canary row updated. No debug code, no game/ changes, no scope creep. factory test tests/sim/test_canary_deploy.gd: PASS; factory gate --item 27 --task 2: PASS (lint, test). HEAD == 3ac81bec3d31, clean tree.
