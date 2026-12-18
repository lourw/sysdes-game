## Goal
A crashed DB Primary with **no standby** stays write-dead for the whole crash window — the window's duration *is* the restore-from-backup time (docs/02-core-loop.md §Failover) — then the primary is back. Lock this with tests and docs; T2 made the crash edge unconditional on `standby`, so the only rule left to prove is "no standby ⇒ no failover op".

## Read first (only these; use the line ranges)
- `sim/simulator.gd:174-185` (as changed by T2): the DbSim crash_started/crash_ended edges; the FailoverOperation is appended only when the node dict has `standby: true`.
- `sim/events.gd:40-47`: `scale()` returns 0.0 for every tick inside `[start, end)`, so the crashed db stays at capacity 0 until the window ends.
- `sim/node_model.gd:22-34`: capacity-0 branch — every inbound request is `dropped`, so the db's `error_rate` is 1.0 for the whole restore.
- `tests/sim/test_failover.gd` (added by T2): copy its level dict, graph and snapshot-loop style.

## Do
- Add no new mechanism. The restore path is: crash edge zeroes the pool (T2) → window runs its full length → `crash_ended` edge calls `DbSim.revive()` (T2). Your job is the test file that pins AC2's three observable facts (writes error for the whole window; no failover op; recovery only at window end) and the doc line.
- Docs: append one bullet under `### Failover` in `docs/02-core-loop.md`: without a standby, write downtime lasts the crash window's duration (the restore from backup); automatic failover ends that window at promotion.

## Verify
- Add `tests/sim/test_db_restore.gd` with the same graph/load as test_failover.gd (client→app(S)→db(S), **no** `standby` key), level `{"curve": [[0, 100.0], [400, 100.0]], "read_share": 0.5, "starting_cash": 1000.0, "revenue_per_request": 0.0, "ticks_per_month": 600.0, "events": [{"kind": "crash", "node": "db", "at": 50, "duration": 180}]}`, seed 12345. Hand-computed load: db S μ=500, ×3 write cost ⇒ 100·(0.5+1.5)=200 units, ρ=0.4 outside the window.
  - `test_restore_keeps_writes_failing_until_window_ends`: s49 db `error_rate` 0.0; s50, s100, s229 db `error_rate` 1.0 (window is [50, 230) — 180 dead ticks); s230 db `error_rate` 0.0 and `rho` ≈ 0.4 (delta 0.01). No backlog carry-over: the capacity-0 branch never accumulates (`node_model.gd:24-34`), so recovery is clean on the very first tick.
  - `test_restore_creates_no_failover_operation`: across ticks 50..230 `sim.operations` is always empty — the ~30 s promotion path exists only with a standby (AC2's "much longer" vs AC1's 30 s).
  - `test_restore_is_not_a_player_action`: `sim.action_log.is_empty()`.
- `factory test tests/sim/test_db_restore.gd`, then the full gate (`make test`, `make lint`).

## Constraints
- Expected size: 0 lines of sim code, ~55-line new test (commit its `.uid`), 1 doc line. If you feel the need to change `sim/` beyond a comment, stop and report — the mechanism is T2's.
- Static types everywhere; `sim/` stays pure; no randomness.

## Out of scope
- Manual replica promotion (data-loss penalty) — out of MVP.
- A timed RestoreOperation with its own duration constant or a `restoring` phase: the level's crash window is the single source of downtime length; do not introduce a second timer.
- Failover behavior itself (T2), standby cost (T1), any UI surface.
