## Goal
Implement the backpressure channel of docs/03 §3 ("Backpressure couples them"): every node's effective capacity this tick is capped by Little's Law using the **previous tick's** response time, so a slow DB exhausts an App whose CPU is idle. Default behavior is unchanged for nodes without a concurrency limit.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:143-150`: the exact formula — `in_flight = λ × response_time(previous tick)`, `effective_capacity = C × min(1, max_concurrency / in_flight_per_instance_at_C)`.
- `sim/simulator.gd:75-136` (`step`): the forward pass; line 99 is `sim.model.step(in_rate)` — the call to cap. Note `_order`, `incoming`, and that `_backward_pass` runs at the end (line 128).
- `sim/simulator.gd:139-170` (`_backward_pass`): writes `node["response_time"]` — record these per tick for the next tick's cap.
- `sim/node_model.gd:21-63` (`step`): `capacity = servers * mu` at line 22; `rho`, backlog, `throughput` all derive from it.
- `sim/components/component_sim.gd:1-47`: the contract; add the `max_concurrency()` hook here (docs/03:132 already names it).
- `sim/components/app_sim.gd:12-19` (`_init`): pattern for reading a node prop with a default.
- `tests/sim/test_backward_pass.gd:1-34`: GUT style, chain builder, `assert_almost_eq`, hand-computed numbers.

## Do
1. `sim/node_model.gd`: add an optional last parameter `capacity_cap: float = INF` to `step`. After line 22, `var capacity: float = minf(float(servers) * mu, capacity_cap)`. Everything else (rho, backlog, wait, throughput) then derives from the capped capacity — do not change any other line.
2. `sim/components/component_sim.gd`: add
   `func max_concurrency() -> int:` → reads `int(_max_conc)` (see below); default 0 = unlimited (docs/03:132). Store the node prop in `_init`: `var _max_conc: int = int(node.get("max_concurrency", 0))`.
3. `sim/components/app_sim.gd`: override so an App defaults to **50** per instance when the node dict has no `max_concurrency` key (explicit key still wins).
4. `sim/simulator.gd`: add `var _prev_resp: Dictionary = {}` (id -> last tick's `response_time`). In the forward pass, before `sim.model.step(in_rate)`:
   `var cap: float = INF`
   `var mc: int = sim.max_concurrency()`
   `var prev_rt: float = float(_prev_resp.get(id, 0.0))`
   `if mc > 0 and prev_rt > 0.0 and in_rate > 0.0:` → `cap = float(mc) * float(sim.model.servers) / prev_rt`  (this is exactly `C × min(1, mc/(λ·rt))` when binding).
   Call `sim.model.step(in_rate, 1.0, cap)` and store `res["effective_capacity"] = cap` (INF when uncapped).
   At the end of `step()` (after `_backward_pass`), rebuild `_prev_resp` from `snap.nodes[id]["response_time"]`.
5. Docs, same commit: at `docs/03-simulation-model.md:135` the paragraph says `max_concurrency` "arrive[s] with request classes" — update it to say `max_concurrency` is implemented (App default 50/instance, node prop `max_concurrency`, 0 = unlimited); the effective-capacity formula is implemented in `sim/simulator.gd`.
6. New file `tests/sim/test_backpressure.gd` (Godot writes a `.uid` next to it — commit both).

## Verify
- Add test `test_slow_db_caps_app_throughput` in `tests/sim/test_backpressure.gd`:
  - Chain `client -> app(size S) -> db(size M, count 10)` via `Design` (copy `_chain()` from test_backward_pass.gd, add `{"size": "M", "count": 10, "max_concurrency": 5}` props on `add_node`). Level `{"curve": [[0, 100.0], [60, 100.0]], "read_share": 0.9}` → 100 req/s. App S CPU load is 100/300 ≈ 0.33. DB gets `100 × (0.9 + 3×0.1) = 120` units/s vs capacity 10 → permanently overloaded, its wait grows every tick.
  - Run 10 ticks. Assert, hand-reasoned: on the last tick app `throughput <= 5.0 / (previous tick's app response_time) + 0.001` (track the previous snapshot in the test), app `rho < 0.5` (CPU stays low — that's the lesson), and app `response_time > 1.0` (raised by the DB).
  - Control: same design with `"max_concurrency": 0` (unlimited), 10 ticks → app `throughput` ≈ 100.0 (`assert_almost_eq ..., 0.01`): the coupling, not the math, caused the cap.
- `factory test tests/sim/test_backpressure.gd` must pass, then `factory gate` (full `make test` + `make lint`) — existing tests must not change behavior since the default cap is unlimited.

## Constraints
- Expected size: ~35 lines of sim changes across 4 files + ~45 lines of test + 1-2 doc sentences. If much bigger, stop and report.
- `sim/` stays pure (`RefCounted` only), static types everywhere, no global `randf()`.
- Tick 0 has no previous response time → uncapped (that is the documented lag).
- Do not change the signature usage of `step` anywhere else; the new parameter must be optional so all existing callers/tests are untouched.

## Out of scope
- Queue decoupling (T2) and timeouts (T3) — do not touch `_backward_pass` logic beyond recording `_prev_resp`.
- Circuit breakers, retries, per-client app timeout.
- UI/snapshot keys beyond `effective_capacity` (no game/ changes).
- Do not "fix" any existing test to make it pass; if one breaks, report it.
