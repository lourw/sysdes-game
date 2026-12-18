Status: done
Gate: PASS (lint, test)
## Changed
- `sim/node_model.gd`: `step()` takes optional `capacity_cap: float = INF`; effective capacity = `min(servers*mu, capacity_cap)`. `rho` deliberately stays rate/raw-capacity (CPU utilization) so AC1's "CPU stays low" is observable and the packet's own `rho < 0.5` assertion holds when the cap binds; backlog/wait/throughput derive from the capped capacity. Default INF = byte-identical old behavior.
- `sim/components/component_sim.gd`: `_max_conc` from node prop `max_concurrency` (0 = unlimited) + `max_concurrency()` hook per docs/03:132.
- `sim/simulator.gd`: `_prev_resp` (id -> last tick's response_time, rebuilt from the snapshot after `_backward_pass`); forward pass computes `cap = mc * servers / prev_rt` when `mc > 0 and prev_rt > 0 and in_rate > 0` (tick 0 uncapped = documented lag), calls `model.step(in_rate, 1.0, cap)`, records `res["effective_capacity"]`.
- `docs/03-simulation-model.md:135`: `max_concurrency` now documented as implemented (node prop, 0 = unlimited; formula in `sim/simulator.gd`), replacing "arrive[s] with request classes".
- `tests/sim/test_backpressure.gd` (+ `.uid`): new.
- `sim/components/app_sim.gd`: NOT changed — see follow-up; packet Do item 3 (App default 50) is infeasible as written.
## Tests
- `test_slow_db_caps_app_throughput` in `tests/sim/test_backpressure.gd`: 500 req/s, App L (rho 0.33), DB S gets 600 units/s vs capacity 500 (backlog 100, wait 0.2 s hand-computed on tick 0); after 10 ticks App throughput == `5 / prev_rt` (Little's Law, explicit `max_concurrency: 5`), App `rho < 0.5` (CPU low), App `response_time > 1.0`. Tick 0 uncapped and `effective_capacity` INF also asserted. Proves AC1.
- `test_unlimited_app_passes_all_traffic`: same design, `max_concurrency: 0` -> App throughput 500.0 after 10 ticks; the coupling, not the queueing math, caused the cap.
- `test_max_concurrency_defaults`: prop drives `max_concurrency()` (7 wins, 0 = unlimited, unset = unlimited).
## Follow-ups
- OWNER DECISION (packet Do item 3 not shipped): "App defaults to 50/instance" conflicts with the packet's hard constraints "existing tests must not change behavior" + "do not fix any existing test". At the saturation levels pinned by `tests/sim/test_simulator.gd` (`test_one_app_saturates_at_400`: 400 req/s x ~0.36 s ~ 146 in flight; `test_new_app_serves_after_60_ticks`: in flight grows past 8000), ANY finite App default caps those backlogs — gate failed 2 existing tests with default 50. Resolution shipped: App inherits unlimited default; caps are opt-in per node prop. To ship 50, those two tests must be re-pinned to the coupled behavior in a follow-up task.
- Packet test math was infeasible as written: "db size M, count 10 ... capacity 10" is actually 10 x 1200 = 12000 units/s, never overloaded at 120 units/s; and it set `max_concurrency: 5` on the DB while asserting the App throughput bound `5.0/prev_rt`, which requires the prop on the App. Kept the structure (chain, rho ~ 0.33, 10 ticks, both assertions, unlimited control) with corrected numbers (App L @ 500 req/s, DB S count 1, prop on App).
- `rho` semantics when capped (raw CPU vs capped capacity) — shipped raw; packet Do item 1's "rho derives from capped capacity" contradicts its own `rho < 0.5` assertion and AC1's "CPU utilization stays low". Worth one clarifying sentence in docs/03 if the owner agrees.
