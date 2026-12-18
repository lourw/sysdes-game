Verdict: PASS

## AC check
- AC2: ✅ `test_reads_return_to_primary_when_all_replicas_down` (edges 0/0/240.0, error_rate 0.0) + `test_replica_saturates_like_any_pool` (hand-computed rho 1.2, backlog 100→200, wait 0.2→0.4, throughput 500, dropped 0, cross-checked against DbSim S). Both would fail on regression: reverting to the T2 guard yields 80/80/80 with visible errors, and any replica table divergence breaks the DB cross-check. Focused test PASS; `factory gate --item 17 --task 3` PASS (lint + full test suite, backward_pass and T2 tests green).

## Review notes (no findings)
- `_replica_split` fallback condition (`healthy.is_empty() and primaries == 0 -> {}`) keeps the packet-mandated T2 guard: no non-replica sink still hits the old path and errors stay visible.
- No division-by-zero: the primary fallback branch only runs when `primaries > 0`; `healthy.size()` is only divided when non-empty.
- Crashed cache + all replicas down does not silently drop traffic: `CacheSim.crash()` resets warmth to 0, so `miss_fraction()` is 1.0 and the full amp lands on the primary.
- Read-through cache in backs is still rejected via `is_sink()` -> old path; healthy path is byte-equivalent to T2 (`test_crashed_replica_gets_no_reads` green).
- Constraints held: only `app_sim.gd` + `test_replica.gd` touched; forbidden files untouched; static types used; `sim/` purity intact (lint passes). Diff is ~66 lines vs the ~35 estimate but the excess is docstring and the mandated tests — not scope creep.
