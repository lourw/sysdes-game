Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/client_sim.gd`: overrode `outbound_shares` — with at least one CDN and at least one other downstream, CDNs share `static_fraction` evenly and the others share `1.0 - static_fraction` evenly; otherwise `{}` (default even split) as before, so CDN-only wiring is untouched. Overrode `edge_static_fraction`: 1.0 towards a CDN and 0.0 towards the others when that split applies, the base share otherwise. A `_split_static` flag, set by `outbound_shares` each tick (the simulator always calls it before reading edge fractions), carries "the split applied" to `edge_static_fraction`, which only sees the target sim.
- `tests/sim/test_cdn.gd`: added the two regression tests (written first; both failed 50/50 before the fix).
## Tests
- `test_cdn_gets_only_static_traffic` in `tests/sim/test_cdn.gd`: client wired to cdn and app (cdn→app→db), 100 req/s, endpoints static 0.25 + one-read 0.75 — proves `client>cdn` 25, `client>app` 75, `cdn>app` 1.25 (5% misses to the origin).
- `test_cdn_is_idle_without_static_endpoints` in `tests/sim/test_cdn.gd`: same topology, endpoints with no static work — proves `client>cdn` is 0 and all 100 req/s go to the App.
- Existing CDN tests (client wired to a CDN only) stayed green unchanged; full `factory gate --item 106 --task 2` PASS (lint, test).
## Follow-ups
- None. Docs already mandate this (docs/03 §3 rule 5, §5 CDN row); no doc change needed.
