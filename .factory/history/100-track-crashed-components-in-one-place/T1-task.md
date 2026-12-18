## Goal
`ComponentSim` owns `crashed`. The simulator turns the flag into zero capacity. Nothing edits `servers` for a crash.
## Read first (only these)
- `sim/components/component_sim.gd`: the base contract
- `sim/components/cache_sim.gd` (`crash`): sets servers to 0 for read-through
- `sim/components/cache_sim.gd` (`revive`): restores them
- `sim/components/db_sim.gd` (`crash`): sets servers to 0
- `sim/components/db_sim.gd` (`revive`): sets servers to 1
- `sim/simulator.gd` (`step`): the events block at the top
- `sim/simulator.gd` (`promote_standby`): failover revives the DB
- `tests/sim/test_cache_events.gd`: helpers and style
## Do
- Move `var crashed: bool = false` to `ComponentSim`, with `crash()` setting it and `revive()` clearing it.
- `CacheSim.crash()` also resets `warmth`. Remove `_crash_servers` and every `servers` change in `CacheSim` and `DbSim`.
- In `step()`, handle the crash edges first, then set `capacity_scale` to 0.0 when the component is crashed, else `_events.scale(...)`.
## Verify
- Add `test_rolling_deploy_during_a_crash_keeps_the_pool` in `tests/sim/test_cache_events.gd`: client, app, read-through cache, db in a chain, 50 req/s, cache crash at tick 2 for 10 ticks. After 5 steps queue a rolling deploy on the cache. After 100 more steps it has 1 server, and `servers` was never negative.
- Failover, DB restore and cache tests must stay green with the same numbers.
## Constraints
- Expected size: ~45 changed lines plus tests. Don't touch `sim/operations/` or `game/`.
