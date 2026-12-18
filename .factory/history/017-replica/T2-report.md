Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/app_sim.gd`: `outbound_shares` now consults a new `_replica_split` helper after the cache-id/backs decomposition. When replicas are wired, ≥1 is healthy, and every back is a sink, each healthy replica gets `read_units / healthy.size()` (`read_units` = `_share`, or `_share * cache.miss_fraction()` on the cache-aside path), crashed replicas get `0.0`, and non-replica backs split `write_units = 3.0 * (1 - _share)` — shares carry the ×3 write cost since `edge_multiplier` only applies to absent downs. The cache-aside cache entry (`0.0 if cache.crashed else _share`) is unchanged. All other wirings (no replica, all replicas crashed, non-sink backs like read-through caches) return exactly what the code returned today.
- `tests/sim/test_backward_pass.gd`: updated `test_weighted_average_of_downstreams` pinned numbers — with the class split the edges are `app>db` 90.0 and `app>replica` 270.0 (app throughput 300, read_share 0.9); expected response time is `app latency + (90.0 * r_db + 270.0 * r_rep) / 360.0` (uneven loads make r_db != r_rep, so the weights are now pinned). Comment rewritten.
- `tests/sim/test_replica.gd` (new, + generated `.uid`): the three AC tests, style of `test_cache.gd`.

## Tests
- `test_reads_prefer_replica_writes_to_db` in `tests/sim/test_replica.gd`: with client -> app S -> {db M, replica M} at throughput 200, `app>replica` = 180 (200 × 0.9) and `app>db` = 60 (200 × 3 × 0.1), `error_rate` = 0 — reads prefer the replica, writes go to the primary.
- `test_reads_split_evenly_across_replicas` in `tests/sim/test_replica.gd`: two replicas + db split the 180 read units evenly (90 each), db keeps the 60 write units.
- `test_crashed_replica_gets_no_reads` in `tests/sim/test_replica.gd`: after `r1.crash()`, `app>r1` = 0.0, healthy replica takes all 180 reads, db keeps 60, `error_rate` = 0.
- `test_weighted_average_of_downstreams` in `tests/sim/test_backward_pass.gd`: backward-pass weighting now follows the class-split edge rates.
- Verified: `factory test tests/sim/test_replica.gd`, `factory test tests/sim/test_backward_pass.gd`, then full gate `factory gate --item 17 --task 2` (lint + all tests, incl. unchanged cache tests) PASS. Test-first: all 3 new tests failed before the implementation (even split gave 80/80/80).

## Follow-ups
- All-replicas-down fallback stays on the old even-split path deliberately (T3); replica saturation tests are also T3.
- Cache-aside + replica combination is implemented per the packet's read_units rule but has no dedicated test (packet specified only the three); a cache-aside miss_fraction test could be added later.
- When replicas are wired without a db, the write fraction is simply absent from shares (existing `unroutable` reporting unchanged), per packet's out-of-scope note.
