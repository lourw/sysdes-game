## Goal
Make the App prefer replicas for reads and keep the primary for writes: `AppSim.outbound_shares` sends the read fraction to healthy replicas (evenly) and the write fraction (×3 units) to the DB, bypassing crashed replicas. This is the flow half of "reads prefer healthy replicas, writes always go to the primary" — `Router.targets` already ranks `replica > db` but the simulator never consults it for flow.

## Read first (only these; use the line ranges)
- `sim/components/app_sim.gd:1-57`: the function you extend. Note `_share` (level `read_share`, default 1.0) and that `edge_multiplier` (amp) only applies when a downstream is ABSENT from the shares dict — so share values must carry the ×3 write cost themselves.
- `sim/simulator.gd:114-127`: how shares are consumed: `rate = throughput * shares[d]` when present, else `throughput * edge_multiplier / downs.size()`.
- `sim/components/replica_sim.gd` (from T1): `ReplicaSim` with `crashed`.
- `tests/sim/test_cache.gd:164-174`: test style — build a Design, `Simulator.new(d, LEVEL, 12345)`, assert on `s.edges["app>x"]`.
- `tests/sim/test_backward_pass.gd:36-57`: a test whose pinned numbers YOU must update (it currently pins the even split).

## Do
In `AppSim.outbound_shares` (`sim/components/app_sim.gd:33-51`), after the existing cache-id/backs decomposition:
- Collect `replicas` = backs whose `sims[b] is ReplicaSim`, and `healthy` = those with `crashed == false`.
- Define `read_units` = `_share` with no cache, `_share * cache.miss_fraction()` on the cache-aside path; `write_units` = `3.0 * (1.0 - _share)`.
- NEW split applies only when `replicas` is non-empty, `healthy` is non-empty, and every back `is_sink()`. Otherwise return exactly what the code returns today (so `app -> db` alone, read-through wiring, and all-replicas-crashed stay byte-identical).
- Under the new split: each healthy replica gets `read_units / healthy.size()`; each crashed replica gets `0.0`; each non-replica back gets `write_units / their count`; the cache-aside cache entry (`0.0 if cache.crashed else _share`) is unchanged. Sum on sinks = `read_units + write_units` = amp — same total as today, just class-split.
- All-replicas-crashed fallback is T3; leave the old path there deliberately.

## Verify
- Create `tests/sim/test_replica.gd` (style: `tests/sim/test_cache.gd:164-174`), with `const LEVEL := {"curve": [[0, 200.0], [300, 200.0]], "read_share": 0.9}` so the app S (C = 300) is unsaturated and throughput = 200:
  - `test_reads_prefer_replica_writes_to_db`: client -> app S -> {db M, replica M}; one step: `edges["app>replica"] ≈ 180.0` (200 × 0.9) and `edges["app>db"] ≈ 60.0` (200 × 3 × 0.1); `error_rate ≈ 0.0`.
  - `test_reads_split_evenly_across_replicas`: two replicas + db: each replica ≈ 90.0, db ≈ 60.0.
  - `test_crashed_replica_gets_no_reads`: two replicas + db; after `sim._sims["r1"].crash()`: `edges["app>r1"] == 0.0`, healthy replica ≈ 180.0, db ≈ 60.0, `error_rate ≈ 0.0`.
- Update `test_weighted_average_of_downstreams` in `tests/sim/test_backward_pass.gd:36-57`: with LEVEL read_share 0.9 and app throughput 300, the edges become `app>db ≈ 90.0` (300 × 0.3) and `app>replica ≈ 270.0` (300 × 0.9); the expected response time becomes `app latency + (90.0 * r_db + 270.0 * r_rep) / 360.0`. Fix the comment too.
- `factory test tests/sim/test_replica.gd` and `factory test tests/sim/test_backward_pass.gd` must pass, then `tests/sim/test_cache.gd` unchanged (its backs are `[db]` only, so the helper is a no-op), then the full gate.

## Constraints
- Expected size: ~70 changed lines across 3 files. If it's much bigger, stop and report.
- `sim/` stays pure, static types everywhere; the simulator itself must not learn about replicas (all routing lives in `AppSim`).
- Don't touch: `sim/router.gd`, `sim/simulator.gd`, `sim/components/replica_sim.gd`, cache tests.

## Out of scope
- All-replicas-down fallback (T3) and replica saturation tests (T3).
- LB-level class routing and the read-through + replica mix (guard keeps them on today's path).
- Counting the unroutable write fraction as errors when no DB is wired (existing `unroutable` reporting is unchanged).
