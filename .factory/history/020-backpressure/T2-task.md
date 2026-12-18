## Goal
Make a Queue break the backpressure coupling (docs/03 §3, "Queue" row): a caller's response time must not include what happens *behind* the queue — the ack is the response — so a slow DB behind a queue no longer slows or caps the App. The queue itself still shows the full downstream wait as lag. Add the failing-behavior test in `tests/sim/test_backpressure.gd` and the minimal fix.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:152-161`: the table — "Queue: Acks right away, so the caller's response time doesn't include the DB. Backpressure stops at the queue and shows up as *lag* instead."
- `sim/simulator.gd:139-170` (`_backward_pass`): the loop mixes `resp.get(d, ...)` (downstream's full response time) into every caller's weighted average — this is what leaks DB time through the queue.
- `tests/sim/test_backpressure.gd`: T1 already created this file with a chain builder and a slow-DB control (`db size M, count 10` at 100 req/s ⇒ wait grows each tick). Extend it; match its style.
- `sim/components/queue.gd:1-22`: QueueSim, 2 ms ack, forwards everything it receives.
- `sim/components/component_sim.gd:22-35`: pattern for contract hooks returning bool (`is_sink`).
- `sim/router.gd:16-25` (`ACCEPTS`) and `sim/simulator.gd:104-127`: `app -> queue -> db` is a legal scalar path (the forward pass splits by edges, the unroutable check passes since the queue accepts the App's classes).

## Do
1. `sim/components/component_sim.gd`: add
   `func decouples_callers() -> bool: return false` — contract hook: nodes behind this one do not add to a caller's response time.
2. `sim/components/queue.gd`: override → `return true`.
3. `sim/simulator.gd` `_backward_pass`: inside the `for d in downs:` loop, use the downstream's **own** latency instead of its full response time when the downstream decouples callers:
   `var d_resp: float = float(snap.nodes[d]["latency"]) if _sims[d].decouples_callers() else float(resp.get(d, 0.0))`
   (guard with `snap.nodes.has(d)` like the outer loop). Use `d_resp` in `w_resp`. Leave `w_err`, the queue's own `response_time` (kept as own latency + downstream = the visible lag), and everything else untouched.
4. Docs, same commit: at the Queue row of the table (`docs/03-simulation-model.md:158`) append "(implemented: `decouples_callers()`)" — or a matching sentence — so doc and code agree.

## Verify
- Add test `test_queue_stops_the_coupling` in `tests/sim/test_backpressure.gd`:
  - Topology A (control, copy T1's): `client -> app(S, max_concurrency 5) -> db(M, count 10)`, level `{"curve": [[0, 100.0], [60, 100.0]], "read_share": 0.9}`, run 10 ticks.
  - Topology B: `client -> app(S, max_concurrency 5) -> queue -> db(M, count 10)` (same props/level), run 10 ticks.
  - On the last tick of B, hand-checked assertions:
    1. `app.response_time ≈ app.latency + queue.latency` (`assert_almost_eq ..., 0.001`) — the coupling is gone; in particular `app.response_time < 0.1`.
    2. `app.throughput >= 99.0` — no concurrency cap, because in-flight = λ·rt is ~2.2 « 5.
    3. `queue.backlog > 0.0` and `queue.response_time > 1.0` — the DB pain surfaced as lag, not app slowness.
  - And on A: `app.throughput < 5.0` (capped), proving the queue made the difference.
- `factory test tests/sim/test_backpressure.gd` must pass, then `factory gate` — `tests/sim/test_queue.gd` and `test_backward_pass.gd` must stay green unchanged.

## Constraints
- Expected size: ~12 lines of sim changes across 3 files + ~35 lines of test + 1 doc sentence. If much bigger, stop and report.
- `sim/` stays pure; static types everywhere.
- The queue's own `response_time` in its snapshot node must keep including downstream (lag display); only what *callers* absorb changes.
- Do not change `w_err` (error propagation) or `snap.error_rate` accounting.

## Out of scope
- Timeouts (T3), cache-hit decoupling, circuit breakers.
- Worker chains (`queue -> worker -> db`) — scalar model treats the queue the same regardless of what's behind it; no special-casing.
- Any UI changes or new snapshot keys.
- Do not modify existing tests.
