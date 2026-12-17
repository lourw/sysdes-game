Status: done
Gate: PASS (lint, test)
## Changed
- `sim/router.gd`: `ACCEPTS["worker"]` corrected `["write"]` → `["job"]` per docs/03 §5 line 230 (Worker Pool's Accepts column). Fixes the blocking finding: a queue (forwards `["job"]`) with a worker directly downstream no longer reports unroutable `["job"]`, and the `PRIORITY["job"] = ["queue", "worker"]` tier is now reachable. `worker.gd`'s `forward_classes() -> ["write"]` kept as the reviewer directed.
- `tests/sim/test_worker.gd`: rewrote `test_router_wires_job_chain` — pins `accepts("worker", "job")` true, `accepts("worker", "write"/"read")` false; pins `Router.PRIORITY["job"] == ["queue", "worker"]` directly; asserts targets drop the worker by rank (not by the accepts filter) when a queue is present, and that the worker tier alone is reachable.
## Tests
- `test_router_wires_job_chain` in `tests/sim/test_worker.gd`: proves the queue→worker job chain routes (blocking scenario), and fails if `PRIORITY["job"]` is reverted to `["queue"]` or if ACCEPTS goes back to `["write"]` — addressing the nit that the old test locked the wrong value and proved nothing about rank.
- `factory test tests/sim/test_worker.gd` PASS (4 tests); `factory gate --item 18 --task 2` PASS (lint, test). No other files touched.
## Follow-ups
- Note for the verifier: `Router.targets()` returns only the top-ranked tier, so `targets()` output alone cannot distinguish `worker` being PRIORITY rank 1 from being absent; the test pins `Router.PRIORITY["job"]` directly to make the documented tier order observable. No docs change needed — router now matches docs/03:230.
