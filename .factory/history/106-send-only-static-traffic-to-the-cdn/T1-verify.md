Verdict: PASS

## AC check
- AC1: ✅ `test_cdn_beside_app_gets_exactly_the_static_requests` (tests/sim/test_request_mix.gd:196): client->cdn->app->db at 100 req/s asserts `cdn.static_fraction * edges["client>cdn"] == 25.0`, and a no-static-endpoint level asserts cdn `static_fraction == 0.0`. Pre-fix the field/loop don't exist (test fails to compile); breaking edge accumulation (`sim/simulator.gd:540`) or `RequestMix.static_share` drives the CDN value to 0.0 -> fails. Non-tautological: edge rate comes from pre-existing throughput logic, the share from the new code.
- Packet verify items: ✅ `test_static_share` (hand-computed 0.25 / 0.0 / mixed / empty-work / zero-sum cases), `test_static_fraction_passes_through_an_lb` (client/lb/app all 0.25 after one step). `factory test tests/sim/test_request_mix.gd` PASS; `factory gate --item 106 --task 1` PASS (lint+test).

## Implementation cross-check vs packet
- `static_share` (sim/request_mix.gd:64): non-empty all-static shares over full share sum, 0.0 no endpoints / zero sum — matches spec; clamped.
- `static_fraction` + `edge_static_fraction` (sim/components/component_sim.gd:13,58); ClientSim sets from level in `_init` and `is_source()` true so the forward loop preserves it; AppSim returns 0.0 on its edges.
- Forward loop (sim/simulator.gd:483,517,540): assignment is before `outbound_shares`, guarded `in_rate > 0` -> 0.0 at no traffic; loop runs in `topo_order` with no `continue` between loop top and assignment, so `static_in` is fully accumulated per node; per-edge accumulation uses the source's `edge_static_fraction(target)` as specified.
- "No existing number changes": diff is +162/-0; `static_fraction` appears nowhere in snapshot/report/game code; full suite green. Determinism/purity untouched (no RNG, sim/ only).
