Status: done
Gate: PASS (lint, test)
## Changed
- `tests/sim/test_db_restore.gd` (+ generated `.uid`): new test file pinning AC2 — crashed DB Primary with no `standby` key stays write-dead for the whole crash window, then recovers. 0 lines of sim code changed, as the packet dictated; the restore path is T2's crash edges + T2's `revive()`.
- `docs/02-core-loop.md`: one bullet under `### Failover`: without a standby the write downtime lasts the crash window's duration (the window *is* the restore from backup), while automatic failover ends that window at promotion.
## Tests
- `test_restore_keeps_writes_failing_until_window_ends` in `tests/sim/test_db_restore.gd`: db `error_rate` 0.0 at tick 49, 1.0 across the [50, 230) window (180 dead ticks), then 0.0 with `rho` ≈ 0.4 (delta 0.01) at tick 230 — clean recovery, no backlog carry-over from the capacity-0 branch.
- `test_restore_creates_no_failover_operation` in `tests/sim/test_db_restore.gd`: `sim.operations` is empty on every tick 50..230 — the ~30 s promotion path exists only with a standby, so downtime is the full window ("much longer" vs AC1).
- `test_restore_is_not_a_player_action` in `tests/sim/test_db_restore.gd`: `sim.action_log` is empty over the whole run — restore is automatic, never an action.
## Follow-ups
- None. Level dict, graph and seed follow test_failover.gd exactly (crash at 50, duration 180, seed 12345); hand-computed ρ = 100·(0.5+1.5)/500 = 0.4 matched the snapshots.
