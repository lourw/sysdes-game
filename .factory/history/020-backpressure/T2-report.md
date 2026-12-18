Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/component_sim.gd`: added contract hook `decouples_callers() -> bool` (base: `false`) — nodes behind this one do not add to a caller's response time.
- `sim/components/queue.gd`: override `decouples_callers() -> true` — the ack is the response.
- `sim/simulator.gd` `_backward_pass`: inside the `for d in downs:` loop, a decoupling downstream contributes only its own `latency` (guarded by `snap.nodes.has(d)`) to `w_resp` instead of its full response time. `w_err`, the queue's own `response_time` (still own latency + downstream = visible lag), and all error accounting untouched.
- `docs/03-simulation-model.md` Queue row: appended "(implemented: `decouples_callers()`)".
- `tests/sim/test_backpressure.gd`: added `_mc_queue_chain()` builder and `test_queue_stops_the_coupling`.
## Tests
- `test_queue_stops_the_coupling` in `tests/sim/test_backpressure.gd`: with a Queue between App and DB, on the last tick `app.response_time ≈ app.latency + queue.latency` (±0.001) and `< 0.1`, `app.throughput ≥ 99` (in-flight 600×0.0221 = 13.2 < mc·servers = 15, cap 15/0.0221 = 679.7 stays open), while `queue.response_time > 1.0` (0.002 + DB wait 2.0 s at backlog 1000) and `db.backlog > 0` — the DB pain surfaces as lag, not app slowness. Control without the queue: `app.throughput < 5.0` and `app.response_time > 1.0`, proving the queue made the difference. Confirmed red before the fix, green after.
- `tests/sim/test_queue.gd` and `test_backward_pass.gd` stay green unchanged (full gate).
## Follow-ups
- Packet numbers corrected, not followed literally: `db M count 10` has 12000/s of capacity and cannot be slow at 100 req/s (rho 0.01), so the chain uses App M×3 (2100/s, mc 5) at 600 req/s into DB S (500/s) — the T1 trick, hand-computed in the test comment.
- The packet's `queue.backlog > 0.0` is not achievable in this scalar model from a slow downstream: the queue's backlog only grows when its own in-rate exceeds 20000/s, which contradicts the packet's own `app.rt < 0.1` + `throughput ≥ 99` under mc 5. The lag assertions are on `queue.response_time` (as the packet's goal sentence defines lag) and the backlog assertion moved to the DB.
- In `app -> queue -> db`, `res["unroutable"]` lists api/read/write at the App and job at the queue (class tables predate scalar routing of jobs to DB); no rate effect, left untouched as out of scope.
