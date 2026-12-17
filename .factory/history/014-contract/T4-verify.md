Verdict: PASS

## AC check
- AC2: ⚠️ weak test — implementation is correct by inspection (`w_resp / wsum` over `snap.edges` weights, reverse-topo walk, sim/simulator.gd:116-147), and the chain test proves own-latency + downstream composition (fails if `_backward_pass` is removed, if own latency or the downstream term is dropped, or if the sink base case breaks). But `test_weighted_average_of_downstreams` is degenerate: both downstreams are sinks (registry maps `replica` to db_sim.gd:11), so both edges carry 1.2x (180/180, asserted) and both response times are identical — any convex combination (unweighted avg, max, min) also passes. The "traffic-weighted" part of AC2 is not pinned by a failing-if-broken test. Packet prescribed this scenario with a wrong premise (1.2x vs 1.0x); builder documented it honestly.

## Findings
- [nit] `tests/sim/test_backward_pass.gd:40-58`: weighting test cannot discriminate weighted vs unweighted averaging (equal weights, equal values). Scenario: change `w_resp / wsum` to `(resp[db]+resp[replica])/2` — whole suite stays green. Fix: add app→{db, cache} (cache is a non-sink, so edge_multiplier gives 1.2 vs 1.0, and the two response times differ) and hand-check the weighted formula.
- [nit] `sim/simulator.gd:139`: the `wsum == 0 → downstream term 0` branch (packet's DECIDED rule) has no test; all test scenarios have traffic on every edge at tick 0.

## Verified
- Focused: `factory test tests/sim/test_backward_pass.gd` → PASS. Full gate `factory gate --item 14 --task 4` → PASS (lint, test).
- Packet compliance: `_backward_pass` called after forward loop, before `snap.error_rate` line (simulator.gd:105); `_p99` and global `snap.error_rate` untouched; snapshot.gd:8-9 comment updated; unroutable rule matches forward pass exactly (`downs.is_empty() and not is_sink()`); reverse-`_order` walk is safe since `topo_order()` guarantees downstreams are computed first (cycles rejected by `add_edge`); error propagation `w_err/rate` matches spec. No scope creep (diff touches only simulator.gd, snapshot.gd, new test); no debug code; static types match existing style.
