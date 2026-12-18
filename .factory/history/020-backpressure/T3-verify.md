Verdict: PASS

## AC check
- AC3: ✅ `test_timeout_default_no_errors`, `test_timeout_below_latency_counts_errors`, `test_timeouts_still_consume_capacity` (7/7 pass, 33 asserts; `factory gate --item 20 --task 3` PASS).
  - Independently re-derived vs node_model.gd:21-63: App S ρ=150/300=0.5, servers=1 → exponent √4−1=1, wait=(1/300)·0.5/0.5=0.00333, latency≈0.0233; DB gets 150·(0.9+3·0.1)=180/s, ρ=0.15, wait≈0.000147, latency≈0.0101; client rt≈0.0335 (assert 0.033±0.005 ✓, no timeout at default 2.0). Timeout 0.01 → timed=rate=150, client error_rate=1.0, app error_rate=0.0.
  - Capacity test: `_chain(0)` at 500 req/s — DB S takes 600/s, backlog +100/tick → 1200 at tick 11, wait 2.4, client rt≈2.43>2.0, timeout_errors=500=rate; db.throughput/backlog and app.throughput identical between tripped (0.01) and untripped (1000.0) runs (±0.001). Cross-run comparison, not tautological: it fails if any timeout path relieves rate/backlog.
  - Tests are falsifiable: missing `timeout_errors` key would throw; wrong default or flipped comparison breaks tests 1/2; downstream propagation breaks test 2's app assertion.

## Deviations (accepted, all documented in test comments)
- Packet's test-3 numbers were internally inconsistent: db(M)×10 = 12000/s cannot exceed any timeout at 100 req/s (rt≈0.02 s), and 5 ticks only reach wait 1.0 s < 2.0 s. Builder used the packet's own other instruction — "same topology/props as `test_slow_db_caps_app_throughput` but max_concurrency 0" — i.e. `_chain(0)` — with 12 ticks; every assertion the packet demanded is present.
- Packet's own hand-calc (ρ=135/1200, exponent 0.725) was wrong; the packet ordered re-derivation from node_model.gd, which the builder did (test comments match my derivation).

## Findings
- [nit] `tests/sim/test_backpressure.gd:130`: no assert pins the constraint that the global `snap.error_rate` (simulator.gd:139) stays drops+unroutable; correct by inspection (timeout block at simulator.gd:195-204 only mutates client node dicts after `errors` is frozen), but `assert_almost_eq(s.error_rate, 0.0, …)` in test 2 would lock it.
- [nit] `tests/sim/test_backpressure.gd:146`: strict `>` boundary (exactly-at-timeout is not an error) is implemented but untested; test 2's comment admits nothing sits at the boundary.

No leftover debug code; diff is sim 19 lines + tests only; existing tests untouched (+85/−0); static types kept; `sim/` stays pure.
