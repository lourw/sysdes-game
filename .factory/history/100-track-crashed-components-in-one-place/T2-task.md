## Goal
One path from crash event to component for all types, and an honest `healthy` value.
## Read first (only these)
- `sim/simulator.gd` (`step`): the events block, and `res["healthy"] = true` in the forward pass
- `sim/components/app_sim.gd` (`_replica_split`): already skips replicas whose `crashed` is true
- `sim/components/replica_sim.gd`: comments that say replicas take no crash edges
- `tests/sim/test_replica.gd`: helpers and style
## Do
- Replace the per-type branches: for every node, `crash_started` calls `crash()` and `crash_ended` calls `revive()`. Only a primary DB with `standby` also starts `FailoverOperation`.
- Set `res["healthy"] = not sim.crashed`.
- Correct the comments in `replica_sim.gd` and `db_sim.gd`.
## Verify
- Add `test_crash_event_routes_reads_to_the_other_replica` in `tests/sim/test_replica.gd`: 400 req/s, read share 0.9, App L, DB L, replicas r1 and r2 (S), r1 crashes at tick 5 for 100 ticks. At tick 39: `app>r1` is 0, `app>r2` is 360, `app>db` is 120, and the error rate is 0.
- Add `test_healthy_follows_the_crash_window` in `tests/sim/test_events.gd`: a DB crash at tick 5 for 10 ticks is unhealthy on ticks 5-14 and healthy on 4 and 15.
- The full gate must pass.
## Constraints
- Expected size: ~35 changed lines plus tests. Don't touch `game/`.
