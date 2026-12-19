Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/worker.gd`: store `_work` (node `work`, at least 1.0) in `_init` and override `edge_multiplier(to)` to `3.0 * _work` when `to.is_sink()`, else 1.0 — the job's `work` is DB writes, and every write costs the DB 3 capacity units (docs/03 §9 DB row "write = 3 units"), same hook shape as `AppSim.edge_multiplier`. `_mu` untouched (it reads the node dict before `_work` is set).
- `tests/sim/test_worker.gd`: added `test_worker_writes_cost_three_units`.
- No worker-to-DB rate expectations existed to update (all `>db` edge assertions are `app>db`/`cache>db`; `test_tracers_end_at_a_queue` has a worker→db chain but asserts only queue/tracer properties, which are structural and unaffected — verified by the gate).
## Tests
- `test_worker_writes_cost_three_units` in `tests/sim/test_worker.gd`: client→queue→worker→DB L chain at 100 req/s; `worker>db` is 300 units/s with `work` 1 (100 jobs x 1 write x 3 units) and 600 with `work` 2 (100 x 2 x 3); DB L at 3000 units/s stays unsaturated. Failed before the change (100.0), passes after.
## Follow-ups
- None. Docs already state writes cost 3 units, so no doc change was needed.
