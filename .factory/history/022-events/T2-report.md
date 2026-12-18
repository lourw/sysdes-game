Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/component_sim.gd`: `outbound_shares` gains trailing `_tick: int` param (base signature).
- `sim/components/app_sim.gd`: same signature addition (`_tick: int`), body unchanged.
- `sim/components/cache_sim.gd`: same signature addition (`_tick: int`), body unchanged.
- `sim/simulator.gd`: passes `snap.tick` into `sim.outbound_shares(...)`.
- `sim/components/lb_sim.gd`: added `HEALTH_CHECK_DELAY := 5`, `_failed_at` dict, and `outbound_shares` override — dead downstreams (capacity_scale <= 0) keep receiving traffic until the failure persists 5 ticks, then get share 0.0 while healthy targets split 1.0; `{}` when nothing removed or nothing healthy (least-surprising fallback per packet).
- `tests/sim/test_lb_health.gd` (+ `.uid`): new test, hand-computed numbers from the packet.
## Tests
- `test_health_check_detection_delay` in `tests/sim/test_lb_health.gd`: proves LB keeps sending 50/100 to crashed app1 with error_rate 0.5 for ticks 0-4, cuts it to 0 and sends 100 to app0 at tick 5, stays cut at tick 29, and re-adds app1 (50/50 split) at tick 30 when the crash window ends.
- Full gate (`make test`, `make lint`) passes; existing App/Cache share behavior unchanged (mechanical signature change only).
## Follow-ups
- None. Out-of-scope items (App-tier health checks, recovery/flapping delay, configurable delay, snapshot `healthy` flag) left untouched as directed.
