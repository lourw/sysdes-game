Status: done
Gate: PASS (lint, test)
## Changed
- `sim/node_model.gd`: `backlog` is now state across steps — each `step()` adds `(rate - C) * dt`, clamps to `[0, max_queue]`; the clamped-off overflow divided by `dt` is the `dropped` rate. Overloaded wait (`backlog > 0` or `rho >= 1`) is `backlog / C`, otherwise the Sakasegawa formula as before. `throughput = min(rate + drained / dt, C)` where `drained` is the backlog actually served (capped at what existed). Zero-capacity short-circuit and `dt == 0` guards kept (no NaN/Inf).
- `tests/sim/test_node_model.gd`: three new tests with hand-computed numbers from the packet.
## Tests
- `test_overload_grows_backlog` in `tests/sim/test_node_model.gd`: C=100, rate=150 → backlog 50 then 100, throughput 100, wait 0.5 then 1.0 (AC2 growth).
- `test_backlog_drains` in `tests/sim/test_node_model.gd`: then rate=50 → backlog 50, throughput 100, nothing dropped (AC2 drain).
- `test_full_queue_drops` in `tests/sim/test_node_model.gd`: max_queue=20, rate=150 → backlog 20, dropped 30, throughput 100 (AC3).
## Follow-ups
- Overflow accounting treats drops as lost immediately; whether dropped requests surface as per-client errors is upstream wiring, not in this packet.
- With `max_queue == 0` and `rho >= 1`, wait reports 0 (queue never holds anything); docs don't specify a different behavior.
