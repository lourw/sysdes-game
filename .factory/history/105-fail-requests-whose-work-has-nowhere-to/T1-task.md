## Goal
The App reports the fraction of requests it can't serve, and the simulator counts them.
## Read first (only these)
- `sim/request_mix.gd`: work per request, from the previous ticket
- `sim/components/app_sim.gd` (`outbound_shares`): where each class goes
- `sim/simulator.gd` (`step`): the `unroutable` branch in the forward pass
- `sim/simulator.gd` (`_backward_pass`): `own_errors`
- `tests/sim/test_backward_pass.gd` (`test_unroutable_traffic_is_error`): style
## Do
- Add `RequestMix.needing(level, classes: Array[String]) -> float`: the share of requests whose endpoint uses any of those classes, divided by the sum of shares. Without usable endpoints: `read_share` for reads, `1 - read_share` for writes, added together, capped at 1.
- Add `ComponentSim.unserved_fraction(downs, sims) -> float`, returning 0.0. `AppSim` overrides it: find which of read, write and job have no target among `downs`, then return `needing` for them. Return 0.0 when the App uses its `{}` even split.
- In `step()`, when `downs` is not empty, add `throughput * unserved_fraction` to `errors` and store it as `res["unserved"]`. In `_backward_pass`, add it to `own_errors`. The path for no wires at all stays as it is.
## Verify
- In `tests/sim/test_backward_pass.gd`: `test_writes_without_a_db_are_errors` (client, App S, one replica, 100 req/s, read share 0.9: run error rate 0.1); `test_jobs_without_a_queue_are_errors` (client, App S, DB M; endpoints 0.9 read and 0.1 write + enqueue: 0.1).
- The full gate must pass. If a test graph lacked a DB by accident, add one instead of loosening the assertion.
## Constraints
- Expected size: ~45 changed lines plus tests. Don't touch `game/`.
