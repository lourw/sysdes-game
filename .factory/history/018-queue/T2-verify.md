Verdict: PASS

## AC check
- AC3: ✅ `tests/sim/test_worker.gd` — `test_worker_runs_job_work` proves the pool runs job work: `_mu = 400/max(1,work)` (work 4, count 2 → mu 100, step(200) → rho 1.0, throughput 200), `test_worker_saturates` (step(500) → rho 1.25, throughput 400, backlog 100), `forward_classes()==["write"]` routes the work to the DB, and `test_router_wires_job_chain` proves queue→worker→db is routable. Non-tautological: dropping the `_mu` override (base 500.0) or the ACCEPTS entry fails assertions. `factory test tests/sim/test_worker.gd` PASS; `factory gate --item 18 --task 2` PASS (lint+test).

## Notes on the two deliberate deviations from the packet (both correct)
- `sim/router.gd:27` uses `"worker": ["job"]`, not the packet's `["write"]`. docs/03 §5 line 230 (cited by the packet itself) lists Worker Pool Accepts = `job`, and the packet's literal value would break AC3: `queue.forward_classes()` is `["job"]`, so with `["write"]` `Router.targets("job", {worker})` is `[]` — jobs would never reach the worker. The fix commit follows the source-of-truth doc and documents the reasoning in the test. Packet erratum, not a code defect.
- `tests/sim/test_worker.gd:26` asserts rho 1.0, not the packet's 0.25. `sim/node_model.gd:33` computes `rho = rate/(servers*mu) = 200/(2*100) = 1.0`; the packet's 0.25 contradicts its own `mu==100` assertion. Hand-math in the test matches the model.

## Everything else per packet
- `sim/components/worker.gd`: cost 40.0, base_latency 0.0, `_mu`, `forward_classes` all as specified; registry entry present; `PRIORITY["job"]==["queue","worker"]`; lines 5-6 comment updated (worker no longer listed as missing); `worker.gd.uid` committed.
- Scope: 6 files, ~72+16 lines across 712934f+2e63bdd — at the ~65-line budget. Forbidden files (level_validator, simulator, node_model, game/, docs) untouched. Static types throughout, RefCounted-only, no rand*, no leftover debug code.

## Findings
- none blocking.
