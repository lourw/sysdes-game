Status: done
Gate: PASS (lint, test)
## Changed
- `sim/tracers.gd`: tracers now end where requests do. In `sample`, a node whose `throughput` is more than 1e-6 (relative) above the sum of its edge weights gets that gap appended to its `cums` table as one extra "absorbed" band (draw range = throughput); a node whose sim reports `decouples_callers()` (Queue) gets no `dests`/`cums` at all, so the walk stops at its ack. In `_walk`, the single per-hop draw (unchanged count → deterministic replays) runs against the widened range; a value at or past the last edge cumulative is an absorbed request: return without edge latency. The hot loop keeps zero extra dict lookups (band folded into `cums`), which the 1 ms perf guard required — an earlier variant with a side `draws` dict measured ~0.7-1% over budget while HEAD passes.
- `docs/03-simulation-model.md` §6: one bullet — a tracer ends where its request does (CDN/read-through cache at the tick's hit probability, or a Queue's ack).
## Tests
- `test_cdn_hits_end_at_the_edge` in `tests/sim/test_tracers.gd`: client→cdn→app→db at 100 req/s (cdn hit_rate 0.95, edge weight 5): of 200 tracers all 200 visit the cdn and between 1 and 30 (mean 10) visit the app — hits end at the edge, misses walk on. Failed before the change (200/200 crossed).
- `test_tracers_end_at_a_queue` in `tests/sim/test_tracers.gd`: client→queue→worker→db at 800 req/s, 20 sim steps: queue throughput holds at 800, no tracer visits the worker, p99 < 0.1 s (was 98.5 s pre-fix because tracers rode the not-yet-booted worker's huge wait).
## Follow-ups
- test_perf.gd sits right at its 1000 µs budget on this machine (HEAD ~990-1000 µs); it is inherently flaky and could use a warmer-up or relative baseline — out of scope here.
- The absorbed band uses the node's own throughput vs its outgoing edge sum; nodes that drop (not absorb) requests still forward at edge weights, unchanged behavior.
