Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/client_sim.gd`: `var timeout: float = 2.0`, read in `_init` from level key `timeout` (default exactly 2.0 s, docs/03:210).
- `sim/simulator.gd` `_backward_pass`: after the main reverse loop, each ClientSim node gets `timeout_errors` = its full rate when its `response_time` strictly exceeds its timeout, else 0.0, and its `error_rate` is rebased to include them (`(error_rate * rate + timed) / rate`, guarded `rate > 0.0`). Only client nodes get the key. Counted after the pass, so timeouts never propagate downstream and the global `snap.error_rate` (drops + unroutable, computed in `step` from the forward-pass `errors` sum) is untouched — no double counting. Nothing changes any rate: capacity consumption is identical.
- Loop vars named `cid`/`cnode`/`crate`/`tmo` instead of the packet's `id`/`node`/`rate`/`to` — GDScript function scope would collide with the main reverse loop's declarations. Semantics identical.
- No doc change: docs/03:210 already specifies this behavior.

## Tests
- `test_timeout_default_no_errors` in `tests/sim/test_backpressure.gd`: chain client→app(S)→db(M) at 150 req/s, default timeout → client response_time ≈ 0.033 (hand-derived 0.0335: app wait (1/300)·0.5/0.5 = 0.00333 → lat 0.0233; db gets 180 units/s, wait (1/1200)·0.15/0.85 = 0.00015 → lat 0.0101), `timeout_errors == 0.0`, `error_rate ≈ 0.0`.
- `test_timeout_below_latency_counts_errors`: same chain, `timeout: 0.01` → `timeout_errors == 150.0` (client rate), client `error_rate ≈ 1.0`, app `error_rate ≈ 0.0` (timeouts stay at the client).
- `test_timeouts_still_consume_capacity`: T1 chain (client→app(L)→db(S), `max_concurrency: 0`) at 500 req/s, 12 ticks, run with `timeout: 0.01` vs `timeout: 1000.0`. Tripped run: client response_time > 2.0 (db backlog 1200 → wait 2.4 s) and `timeout_errors == 500`; `db.throughput`, `db.backlog` (> 0, not vacuous) and `app.throughput` equal between runs (±0.001) — timeouts relieved no capacity.

## Follow-ups
- The packet's test-3 topology ("app(S) -> db(M, count 10) at 100 req/s") cannot be slow — 12000 units/s of DB for 120 units/s offered, client rt ≈ 0.03 s, so "response_time > 2.0" is unreachable; and "5 ticks" is too few for any starvable DB to pass 2.0 s. Followed T2's in-file precedent ("sized to actually starve") and documented the substitution in the test comment.
- Packet's hand-calc notes have typos (exponents "√6−1"/"0.725"); the actual formula for 1-server nodes gives exponent 1 — final numbers still match (re-derived above).
- UI display of `timeout_errors`, app-side timeouts, fast-fail: out of scope per packet.
