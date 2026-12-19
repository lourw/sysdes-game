Status: done
Gate: PASS (lint, test)
## Changed
- `sim/request_mix.gd`: added `static_share(level) -> float` — shares of endpoints whose work is non-empty and every item `op == "static"`, over the share sum; 0.0 without endpoints or at a zero share sum (the legacy mix has no static class).
- `sim/components/component_sim.gd`: added `var static_fraction: float = 0.0` and `edge_static_fraction(_to) -> float` returning it, so every outgoing edge carries the node's share by default.
- `sim/components/client_sim.gd`: `_init` sets `static_fraction = RequestMix.static_share(level)`.
- `sim/components/app_sim.gd`: overrides `edge_static_fraction` to 0.0 — an App's downstreams do api work, never static.
- `sim/simulator.gd` (`step`): forward loop keeps `static_in` (id → req/s); before `outbound_shares`, a non-source node sets `static_fraction = static_in / in_rate` (0.0 at no traffic); each edge adds `rate * edge_static_fraction(target)` to its target. Edge rates are untouched, so no existing number changes.
- `tests/sim/test_request_mix.gd`: added the new tests (file is now mix + static-share propagation).
## Tests
- `test_static_share` in `tests/sim/test_request_mix.gd`: static 0.25 + read 0.75 → 0.25; api-only and no-endpoints → 0.0; unnormalized shares; mixed-work and empty-work endpoints are not static.
- `test_static_share_zero_share_sum` in `tests/sim/test_request_mix.gd`: zero share sum → 0.0 (no division).
- `test_static_fraction_passes_through_an_lb` in `tests/sim/test_request_mix.gd`: client → lb → app S → DB M at 100 req/s; after one step client, lb and app all carry `static_fraction` 0.25.
- `test_cdn_beside_app_gets_exactly_the_static_requests` in `tests/sim/test_request_mix.gd`: AC1 regression — a CDN wired beside an App (client → cdn → app → db) carries exactly the level's static requests (0.25 × its 100 req/s input = 25 req/s), and 0.0 with no static endpoint.
## Follow-ups
- T2 (route static from the client to the CDN) and T3 (keep static out of the App's DB work) still do the routing; T1 only carries the share, so edge rates and existing numbers are unchanged by design.
- `static_in` tracks traffic edges only: Operation extra load (replica sync) rides `incoming` and dilutes a node's `static_fraction` — per the packet's formula; T2/T3 can special-case it if needed.
