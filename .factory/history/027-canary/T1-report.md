Status: done
Gate: PASS (lint, test)
## Changed
- `sim/operations/canary.gd` (new + .uid): `CanaryDeploy extends Operation`; one-pool weighted blend `mu = mu_old * (1 + w*(mult-1))` at w=0.05 → 0.25 → land; each stage `ProvisionOperation.TOTAL_TICKS` (65); at 100% restores `mu_old` first then `apply_release` so the landed value is bit-identical to big-bang; `boot_remaining` = stage rest + 65 while at 5%; no cost.
- `sim/simulator.gd`: added `mu_of(id)` and `set_mu_value(id, value)` accessors next to `move_servers` (same comment style), and routed `strategy == "canary"` in `_make_operation` after the big_bang line.
- `docs/03-simulation-model.md`: extended the Canary row with the one-mixed-pool blend formula and the 65-tick stage window.
- `tests/sim/test_canary_deploy.gd` (new + .uid): AC1 test.
## Tests
- `test_canary_steps_5_25_100` in `tests/sim/test_canary_deploy.gd`: proves the ramp with hand-computed rho — tick 1 phase `canary_5`, booting [130], rho 280/429; tick 65 still 5%; tick 66 phase `canary_25`, booting [65], rho 56/93; tick 130 still 25%; tick 131 ops empty, rho 7/15 (= big-bang landed), cash 978.0 (canary costs nothing), action_log 1 entry at tick 1.
## Follow-ups
- Packet said the accessor is `set_mu`; renamed to `set_mu_value` because `test_simulator_has_no_type_checks` bans the substring `_mu(` in simulator.gd (it also bans it inside comments). `set_mu(` matched. Renaming avoids weakening that guard; noted in the accessor's docstring.
- The packet's verify steps assumed intermediate ticks were stepped through (its literal sequence of `sim.step()` calls only reaches tick ~5); the test adds the 64/65-tick stepping loops its own expected values require.
- Halt/rollback (T2), strategy UI, bad-release handling: untouched per out-of-scope.
