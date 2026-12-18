## Goal
Finish AC2: when every wired replica has crashed, the App sends reads back to the primary (no errors — same "degrade, never error" behavior as a down cache-aside cache), and pin down that a saturated or crashed replica behaves like any server pool.

## Read first (only these; use the line ranges)
- `sim/components/app_sim.gd` (`outbound_shares`, as left by T2): the healthy-replica split; you add the zero-healthy branch.
- `tests/sim/test_cache.gd:164-174` (`test_cache_aside_falls_back_when_down`): the bypass-test pattern to mirror.
- `tests/sim/test_replica.gd` (from T2): file you extend; `LEVEL` there is `{"curve": [[0, 200.0], [300, 200.0]], "read_share": 0.9}` — app S throughput 200.
- `sim/node_model.gd:21-54` (`step`): overload math — backlog accumulates `(rate - capacity) * dt`, `wait = backlog / capacity` above rho 1, drops only past `max_queue` (INF by default).

## Do
- In `AppSim.outbound_shares`: when `replicas` is non-empty, every back `is_sink()`, but `healthy` is empty AND at least one non-replica sink back exists — give each crashed replica `0.0` and split `read_units + write_units` evenly over the non-replica sinks (with one DB: db edge = `1.2 * throughput` at read_share 0.9, exactly today's amp value). Keep the T2 guard: with no non-replica sink the old path stays (traffic hits the dead replica and errors visibly, not silently vanishes).
- No changes to `ReplicaSim` itself; saturation needs no code.

## Verify
- Extend `tests/sim/test_replica.gd`:
  - `test_reads_return_to_primary_when_all_replicas_down`: client -> app S -> {db M, r1 M, r2 M}; `sim._sims["r1"].crash()` and `sim._sims["r2"].crash()`, then a step: `edges["app>r1"] == 0.0`, `edges["app>r2"] == 0.0`, `edges["app>db"] ≈ 240.0` (200 × (0.9 read + 3 × 0.1 write)), `error_rate ≈ 0.0`.
  - `test_replica_saturates_like_any_pool` (unit, hand-computed): `var r := ReplicaSim.new({"size": "S"}, {})` (c = 1, mu = 500): `r.model.step(600.0)` -> `rho ≈ 1.2`, `backlog ≈ 100.0`, `wait ≈ 0.2` (100 / 500), `throughput ≈ 500.0`, `dropped ≈ 0.0`; second `step(600.0)` -> `backlog ≈ 200.0`, `wait ≈ 0.4`. Then `DbSim.new({"size": "S"}, {}).model.step(600.0)` returns the same `rho`/`backlog`/`wait`/`throughput` — same tables, same pool math.
- `factory test tests/sim/test_replica.gd` must pass, then the full gate (all T2 tests and `test_backward_pass.gd` must stay green — the healthy path is untouched).

## Constraints
- Expected size: ~35 changed lines across 2 files. If it's much bigger, stop and report.
- `sim/` stays pure, static types everywhere.
- Don't touch: `sim/router.gd`, `sim/simulator.gd`, `sim/components/replica_sim.gd`, `tests/sim/test_backward_pass.gd`.

## Out of scope
- Replica recovery (no un-crash exists for any component yet).
- Crash events from level data and LB detection delay (separate sim feature).
- The no-DB topology (replica-only with all crashed): deliberately left erroring via the old path.
