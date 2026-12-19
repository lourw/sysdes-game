Verdict: PASS

## AC check
- AC1: ✅ `test_cdn_gets_only_static_traffic` + `test_cdn_is_idle_without_static_endpoints` (tests/sim/test_cdn.gd) run the real `Simulator.step()` and assert hand-computed edge rates (25/75/1.25; 0/100). Pre-fix, `ClientSim` had no `outbound_shares`, so the simulator's fallback split (simulator.gd:541-543, `edge_multiplier/downs.size()`) gave 50/50 — both tests would fail on the parent commit; both pass now. Focused `factory test tests/sim/test_cdn.gd` PASS; `factory gate --item 106 --task 2` PASS (lint+test).
- Packet extras honored: CDN-only client wiring returns `{}` (client_sim.gd:51-52), so existing CDN tests (test_cdn.gd:37/:110, test_request_mix.gd:200, test_tracers.gd:88) exercise unchanged paths; diff touches no existing test.

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/components/client_sim.gd:63`: the `edge_static_fraction` override has no test that would fail if it regressed. Edge *rates* come from `outbound_shares`; reverting this override to the base (`return static_fraction`) still passes every test, yet misclassifies traffic (CDN's `static_fraction` becomes 0.25 instead of 1.0; App counts 18.75 of its 76.25 req/s as static instead of 1.25). Scenario: future refactor drops the override → static accounting downstream silently wrong, suite green. Fix: in `test_cdn_gets_only_static_traffic`, also assert `_sims["cdn"].static_fraction == 1.0` and `_sims["app"].static_fraction ≈ 1.25/76.25`.
- [nit] `sim/components/client_sim.gd:8`: `_split_static` is hidden cross-call state. Safe today — the only reader is simulator.gd:541, always inside the same node iteration that called `outbound_shares` at :521 — but it silently goes stale if the simulator ever calls `edge_static_fraction` outside that window. The comment documents this; consider a re-read guard or recomputing from `downs` if the loop is ever split.

## Notes (verified non-issues)
- Shares sum to 1.0 for any `static_fraction` ∈ [0,1]; multi-CDN split is even per packet.
- No RNG added (determinism holds); no Node/SceneTree refs (sim purity holds); no leftover debug code; diff scope (~33 impl lines + tests) matches the packet's ~30-line estimate; docs/03:116 rule 5 unchanged and consistent.
