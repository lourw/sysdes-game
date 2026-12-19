## Goal
The client sends static traffic to a CDN and everything else past it.
## Read first (only these)
- `sim/components/client_sim.gd`: gets the override
- `sim/components/lb_sim.gd` (`outbound_shares`): the hook's shape
- `sim/components/cdn.gd`: the relay
- `tests/sim/test_cdn.gd`: style
## Do
- In `ClientSim`, override `outbound_shares`. With at least one CDN and at least one other downstream: CDNs share `static_fraction` evenly, the others share the rest evenly. Otherwise return `{}`, as now.
- Override `edge_static_fraction`: when that split applies, 1.0 towards a CDN and 0.0 towards the others.
## Verify
- In `tests/sim/test_cdn.gd`: `test_cdn_gets_only_static_traffic` (client wired to cdn and app, cdn to app, app to db; 100 req/s; static 0.25 and one-read 0.75: `client>cdn` 25, `client>app` 75, `cdn>app` 1.25); `test_cdn_is_idle_without_static_endpoints` (`client>cdn` is 0).
- Existing CDN tests, where the client has only a CDN, must stay green unchanged.
## Constraints
- Expected size: ~30 changed lines plus tests.
