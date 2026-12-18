## Goal
Implement client timeouts (docs/03:210): requests whose end-to-end response time exceeds the client's timeout (default 2 s, level key `timeout`) count as `timeout` errors — and still consume capacity (timeouts must not relieve load anywhere downstream).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:208-210`: "**Timeouts:** each client has a timeout (default 2s). Requests whose end-to-end latency exceeds it count as **errors (`timeout`)**. They still consumed capacity on the way."
- `sim/simulator.gd:139-170` (`_backward_pass`): after this loop every node dict has `response_time`; this is where timeout errors get counted (end of the method).
- `sim/simulator.gd:95-129` (`step`): `errors` (the global `snap.error_rate` sum) counts only drops + unroutable — leave it alone; timeouts reach `snap.error_rate` through the client node's own `error_rate`.
- `sim/components/client_sim.gd:1-26`: ClientSim; add the timeout here (it is a *client* setting).
- `tests/sim/test_backward_pass.gd:9-33`: style + the `client -> app(S) -> db(M)` chain at 150 req/s whose response time is ≈ 0.033 s (hand-computed below).

## Do
1. `sim/components/client_sim.gd`: `var timeout: float = 2.0`; in `_init`: `timeout = float(level.get("timeout", 2.0))`.
2. `sim/simulator.gd` `_backward_pass`, after the main reverse loop: for each id whose `_sims[id] is ClientSim` and that has a snapshot node,
   `var to: float = (_sims[id] as ClientSim).timeout`
   `var timed: float = float(node["response_time"]) > to ? float(node["rate"]) : 0.0` (strict `>`; exactly-at-timeout is not an error)
   `node["timeout_errors"] = timed`
   `node["error_rate"] = (float(node["error_rate"]) * float(node["rate"]) + timed) / float(node["rate"]) if float(node["rate"]) > 0.0 else 0.0`
   (guard `rate > 0.0`). Only client nodes get the `timeout_errors` key. Errors still propagate downstream→upstream only: a client's timeout does not add errors to its downstreams.
3. Docs are already correct (docs/03:210) — no doc change unless behavior differs; if it does, update the doc in the same commit.
4. Hand-computed numbers for the tests (re-derive them yourself with `sim/node_model.gd:21-63` before writing asserts; do not tune asserts to a run):
   - Chain `client -> app(S) -> db(M)`, level `{"curve": [[0, 150.0], [60, 150.0]], "read_share": 0.9}`. App: C = 300, ρ = 0.5, service = 1/300, wait = service × 0.5^(√6−1)/(1−0.5) ≈ 0.00334 → `app.latency ≈ 0.0233`. DB M: ρ = 135/1200 = 0.1125, service = 1/1200, exponent ≈ 0.725 → wait ≈ 0.0100 → `db.latency ≈ 0.0100`. Client `response_time = 0 + app.latency + db.latency ≈ 0.033`.

## Verify
- Add to `tests/sim/test_backpressure.gd` (file exists from T1/T2; match its style):
  1. `test_timeout_default_no_errors`: the chain/level above, one tick → client `timeout_errors == 0.0`, `error_rate ≈ 0.0`, and client `response_time ≈ 0.033` (`assert_almost_eq ..., 0.005`) — well under the 2 s default.
  2. `test_timeout_below_latency_counts_errors`: same but level `{"curve": ..., "read_share": 0.9, "timeout": 0.01}` → client `timeout_errors == client rate (150.0)` (`assert_almost_eq ..., 0.01`), `client.error_rate ≈ 1.0`, and `app.error_rate ≈ 0.0` (timeouts stay at the client; nothing downstream failed).
  3. `test_timeouts_still_consume_capacity`: slow-DB chain `client -> app(S) -> db(M, count 10)` at 100 req/s (same topology and props as `test_slow_db_caps_app_throughput`, but `"max_concurrency": 0` so no cap interferes), run 5 ticks. Run once with `"timeout": 0.01` and once with `"timeout": 1000.0` (never trips). Assert in the tripped run: client `response_time > 2.0` and `timeout_errors == client rate`; and `db.throughput`, `db.backlog`, `app.throughput` are equal between the two runs (`assert_almost_eq ..., 0.001`) — the timeout changed nothing about the load consumed.
- `factory test tests/sim/test_backpressure.gd` must pass, then `factory gate`.

## Constraints
- Expected size: ~12 lines of sim changes across 2 files + ~45 lines of test. If much bigger, stop and report.
- `sim/` stays pure; static types everywhere.
- `snap.error_rate` (the global sum) must not double-count timeouts — it stays drops + unroutable as today.
- Timeout applies to client nodes only (docs/03:210 says "each client"); the app-side timeout setting is a later chapter.
- Strict `>` comparison; default exactly 2.0 s.

## Out of scope
- App-level timeouts, fast-fail relieving in-flight (docs/03:159 — later), retries, circuit breakers, tracer-based p99 timeouts (docs/03:244 — tracers don't exist yet).
- Revenue/economy changes: keep `cash` accounting as is.
- UI display of `timeout_errors`.
- Do not modify existing tests.
