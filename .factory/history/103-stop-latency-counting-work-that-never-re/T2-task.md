## Goal
Tracers follow the real flow split, so p50 and p99 show what players built.
## Read first (only these)
- `sim/tracers.gd` (`sample`): builds `dests` and `cums` per node
- `sim/tracers.gd` (`_walk`): picks the next node
- `sim/components/component_sim.gd` (`decouples_callers`): true for the Queue
- `tests/sim/test_tracers.gd`: style
## Do
- In `sample`, give a node no `dests` when `sims[id].decouples_callers()`.
- Keep a total per node: the node's `throughput` when it is more than 0.000001 (relative) above the sum of its edge weights, else that sum.
- In `_walk`, draw `u` against that total. If `u` is past the last cumulative weight, the request was absorbed: return the total without adding edge latency.
- Keep exactly one draw per hop, as now, so runs stay deterministic.
## Verify
- In `tests/sim/test_tracers.gd`: `test_cdn_hits_end_at_the_edge` (client, cdn, app, db at 100 req/s: of 200 tracers, all visit the cdn and between 1 and 30 visit the app; the mean is 10); `test_tracers_end_at_a_queue` (client, queue, worker, db at 800 req/s: after 20 steps no tracer visits the worker, and p99 is under 0.1 s).
- The full gate must pass. If a seeded expectation shifts, explain why by hand in a comment.
## Constraints
- Expected size: ~25 changed lines plus tests. Don't touch `sim/simulator.gd`.
