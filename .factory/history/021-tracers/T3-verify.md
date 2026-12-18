Verdict: PASS

## AC check
- AC2: ✅ `test_endpoint_percentiles` proves per-endpoint p50/p95/p99+count: both keys every tick, `tagged == Tracers.COUNT`, 0.7/0.3 share bands over 20000 draws, p50≤p95≤p99 per endpoint per tick, and per-endpoint mean p99 within 25% of overall p99. Overall half + M/M/1 theory hold via pre-existing `test_p99_matches_mm1_theory` (hand-computed 0.011+ln(100)/2400, 300 ticks, ±10% band). `test_no_endpoints_no_stats` covers the empty path and `to_dict()["endpoint_stats"]`. Tests are non-tautological: each assertion fails if grouping, tagging, or percentile ordering breaks.

## Evidence
- `factory test tests/sim/test_tracers.gd` → PASS; `factory gate --item 21 --task 3` → lint+test PASS.
- Constraints honored: grouping (`sim/simulator.gd:157-176`) reads only `snap.tracer_endpoints`/`tracer_totals`, no RNG, no re-draw; a fresh Dictionary is built per endpoint (and `Tracers.percentiles` duplicates before sorting, so `tracer_totals` is never mutated); one pass over the arrays; empty endpoints omitted. `e_idx` can only be -1 or a valid index because tags and `eps` come from the same `_level["endpoints"]` within one `step()`. Diff touches only the 4 allowed files; docs updated in-commit; `sim/` purity kept (lint passes).

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/simulator.gd:173`: two endpoints sharing a `name` silently overwrite each other's entry in `endpoint_stats` (later index wins, earlier count lost). Data-error scenario only, not in any level; consider summing or asserting unique names if levels ever grow.
