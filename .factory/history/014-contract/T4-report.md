Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: added `_backward_pass(snap: Snapshot) -> void`, called in `step()` right after the forward loop and before the `snap.error_rate = ...` line. It walks `_order` in reverse (same pattern as `_p99`) and for each node computes `response_time = nodes[id]["latency"] + (Σ w·resp[d]) / Σ w` with `w = snap.edges["id>d"]` (downstream term 0 when Σ w == 0 or no downstreams), and `error_rate = (own_errors + Σ w·err[d]) / nodes[id]["rate"]` when rate > 0 else 0.0, where own_errors = `dropped` + (`throughput` when the node has no downstream and `not _sims[id].is_sink()`, i.e. unroutable). Stores both on `snap.nodes[id]`; `resp`/`err` kept in local Dictionaries keyed by id. `_p99` and the global `snap.error_rate` untouched.
- `sim/snapshot.gd`: `nodes` comment now says the dict also carries `response_time` and `error_rate` from the backward pass.
- `tests/sim/test_backward_pass.gd`: new test file (Godot wrote its `.uid` on import).
## Tests
- `test_chain_response_times_add_up` in `tests/sim/test_backward_pass.gd`: chain client→app(S)→db(M) at 400 req/s — db (sink) response == its own latency; app == its latency + db's (single downstream, weight 1); client sees the full sum (own latency 0). Proves AC2's sum-along-the-path.
- `test_weighted_average_of_downstreams` in `tests/sim/test_backward_pass.gd`: client→app(S)→{db(M), replica(M)} — pins both edges at 180 (= 1.2× of the 150 even split, tick-0 throughput 300) and checks app's response against the hand-computed convex combination (1.2·resp_db + 1.0·resp_replica)/2.2.
- `test_unroutable_traffic_is_error` in `tests/sim/test_backward_pass.gd`: client→app with no downstream at 100 req/s — app error_rate == 1.0 (unroutable throughput) and client == 1.0 (propagated at weight 1).
- `test_stable_chain_has_no_errors` in `tests/sim/test_backward_pass.gd`: client→lb→app(S)→db(M) at 100 req/s — error_rate 0.0 at every node.
- Full gate (lint + all GUT tests) green; existing simulator tests pinning `_p99` and global error_rate unaffected.
## Follow-ups
- The packet's premise that the app→replica edge carries 1.0× of the split is wrong for the current code: `replica` maps to `DbSim` in the registry, `is_sink()` is true, so `AppSim.edge_multiplier` applies amp (1.2) to it too — both edges carry 1.2×. The weighting assertion still holds because both downstreams are identical M-size (equal response times make every convex combination equal), and the implementation reads the true edge weights so it is correct in general; a future packet may want to pin this wording or add a genuinely non-sink second downstream to exercise asymmetric weights.
- Backpressure using the previous tick's response_time (docs/03 §3 channel 3) still out of scope, as the packet said.
