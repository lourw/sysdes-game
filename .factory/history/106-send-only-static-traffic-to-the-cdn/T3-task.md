## Goal
Serving a static file costs App capacity and nothing behind it.
## Read first (only these)
- `sim/request_mix.gd` (`per_request`): averages over all endpoints
- `sim/components/app_sim.gd` (`outbound_shares`): shares per incoming request
- `sim/components/app_sim.gd` (`unserved_fraction`): must ignore static requests too
- `tests/sim/test_app_static.gd`: style
## Do
- `per_request` and `needing` leave out static-only endpoints and divide by the remaining shares, so they describe API requests. If only static endpoints exist, all counts are 0.
- In `AppSim`, multiply every class share and the unserved fraction by `1.0 - static_fraction`.
## Verify
- In `tests/sim/test_app_static.gd`, add `test_static_requests_cause_no_db_work`: same graph and level as T2's first test. `app>db` is 75 although the app receives 76.25. Without the CDN, the app receives 100 and `app>db` is still 75.
- The full gate must pass.
## Constraints
- Expected size: ~25 changed lines plus tests. Don't touch `sim/simulator.gd`.
