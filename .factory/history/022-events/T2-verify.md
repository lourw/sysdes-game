Verdict: PASS

## AC check
- AC1: ✅ `test_health_check_detection_delay` (tests/sim/test_lb_health.gd) proves both halves: ticks 0-4 keep `lb>app1 == 50.0` with `error_rate == 0.5` (traffic to the dead downstream errors), tick 5 reroutes (`lb>app1 == 0.0`, `lb>app0 == 100.0`, `error_rate == 0.0`), tick 29 stays excluded (crash window [0,30) confirmed in events.gd:39), tick 30 rejoins at 50/50. Mutation-proof: deleting the `outbound_shares` override fails the tick-5 asserts (even split forever); setting `HEALTH_CHECK_DELAY` to 0 fails the tick-0 asserts.

## Evidence
- Timing math verified by hand: `_failed_at[app1]=0` recorded at tick 0; first skip at `tick - 0 >= 5` (sim/components/lb_sim.gd:29); simulator applies event scales (sim/simulator.gd:93) before the routing loop reads `capacity_scale` at sim/simulator.gd:26, so the LB sees the current tick's crash state.
- Signature change is complete: all 4 definitions and the sole call site (`sim/simulator.gd:131`) take `tick`; no test or UI code calls `outbound_shares` directly.
- `factory test tests/sim/test_lb_health.gd` → PASS; `factory gate --item 22 --task 2` → PASS (lint + full suite).
- Constraints held: diff is 91/-4 across 7 files matching the packet; `app_sim.gd`/`cache_sim.gd` only gained `_tick`; `node_model.gd`/`events.gd` untouched; `sim/` stays RefCounted-pure with static types; `.uid` committed; no debug code.

## Findings
- [nit] `sim/components/lb_sim.gd:36-37`: the all-skipped branch (`return {}` so errors keep flowing) has no test; the packet did not require one, and it is the least-surprising fallback. Consider covering it in a later item if a multi-replica LB scenario appears.
