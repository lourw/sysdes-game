Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/component_sim.gd`: added two virtuals with base behavior — `warm(_in_rate)` (no-op, only caches care) and `outbound_shares(_downs, _sims)` returning `{}` = default even split.
- `sim/components/app_sim.gd`: stored `read_share` as `_share` (reused for `_amp`); overrode `outbound_shares` for cache-aside — first cache-aside `CacheSim` downstream gets `_share` (0.0 while crashed = bypass), backing stores split `3*(1-share) + share*miss_fraction()`; `{}` when no such cache or no backs.
- `sim/simulator.gd`: restructured the forward loop of `step()` — captures `in_rate`, computes `shares = sim.outbound_shares(downs, _sims)` before warming (start-of-tick warmth), `if downs.is_empty()/else` replaces the early `continue`, edge rate is `throughput * (shares[d] if present else edge_multiplier/downs.size())`, and `sim.warm(in_rate)` runs once per node including sinks.
- `tests/sim/test_cache.gd`: appended `ASIDE_LEVEL` fixture, `_aside_design()` and the two cache-aside tick-loop tests.

## Tests
- `test_cache_aside_split_and_warming` in `tests/sim/test_cache.gd`: proves the App sends 216 of 240 to the cache and 288 DB units cold (rho 288/1200), warmth caps at 1.0 (0.005*216*1), then tick 2 drops the DB edge to 261 with hit 0.125 and zero error rate.
- `test_cache_aside_falls_back_when_down` in `tests/sim/test_cache.gd`: proves that after `crash()` the app>cache edge is 0.0, the DB takes full 288 units, and error_rate stays 0.0 (degrades, never errors).
- `tests/sim/test_simulator.gd` still passes (app>db == 360 amp with no cache — default path unchanged).

## Follow-ups
- Read-through forwarding and crashed-read-through failures are T3/T4 per the packet; read-through caches keep the even split and sink behavior here.
- Note (not changed): the default edge rate is now computed as `throughput * (multiplier / n)` instead of `(throughput / n) * multiplier` per the packet's formula; identical for powers-of-two fan-outs and within 1 ulp otherwise — all existing tests pass unchanged.
