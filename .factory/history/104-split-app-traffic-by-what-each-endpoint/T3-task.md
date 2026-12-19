## Goal
A job's writes load the DB like an App's writes.
## Read first (only these)
- `sim/components/worker.gd`: `work` is writes per job
- `sim/components/app_sim.gd` (`edge_multiplier`): the hook to copy
- `tests/sim/test_worker.gd`: style and any edge numbers
## Do
- Store `work` (at least 1.0) in `WorkerSim` and override `edge_multiplier(to)`: `3.0 * work` when `to.is_sink()`, else 1.0.
- Update any worker-to-DB expectation, with the sum in a comment.
## Verify
- Add `test_worker_writes_cost_three_units` in `tests/sim/test_worker.gd`: client, queue, worker, DB L in a chain at 100 req/s: `worker>db` is 300 with `work` 1 and 600 with `work` 2.
- The full gate must pass.
## Constraints
- Expected size: ~10 changed lines plus tests.
