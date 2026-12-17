## Goal
Add the Worker Pool component to the sim (`sim/components/worker.gd`): it consumes jobs and runs each job's `work` (usually DB writes) — a node pool whose service rate is reduced by the work units each job costs (docs/03 §5 line 230, §9 line 336).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:230` + `:336` (Worker row): 400 writes/s per instance, $40/month. A job's `work` is counted in the same capacity units as the DB (docs/03:47 explains `work` fan-out).
- `sim/components/queue.gd` (merged by T1): the sibling component — copy its structure exactly.
- `sim/components/component_sim.gd:12-19`: `_init` builds `model` from `count` × `_mu(node)`; overriding `_mu` is how a subclass scales service rate.
- `sim/components/registry.gd:6-12` (`TYPES`) and `sim/router.gd:4-26` (`PRIORITY`, `ACCEPTS`).
- `tests/sim/test_queue.gd` (from T1): test style to copy.

## Do
- Create `sim/components/worker.gd`: `class_name WorkerSim extends ComponentSim`.
  - `_init(node, level)`: `super(node, level)`; `monthly_cost = 40.0`; `base_latency` stays 0.0 (docs §9 has no base latency for workers).
  - `_mu(node) -> float`: `400.0 / maxf(1.0, float(node.get("work", 1)))` — one worker does 400 writes/s, so a job costing N write units runs at 400/N jobs/s.
  - `forward_classes() -> Array[String]`: `["write"]` (the job's work goes to the DB; a write-capable downstream accepts it).
- `sim/components/registry.gd`: add `"worker": preload("res://sim/components/worker.gd"),` to `TYPES`.
- `sim/router.gd`: add `"worker": ["write"],` to `ACCEPTS`; set `PRIORITY["job"]` to `["queue", "worker"]` (queue first, then workers); fix the lines 5-6 comment if it still names worker as missing.
- Do NOT touch `sim/level_validator.gd`, `sim/simulator.gd`, `sim/node_model.gd`, `game/`, or docs.

## Verify
- Add `tests/sim/test_worker.gd` (extends GutTest), hand-computed:
  - `test_worker_registry_defaults`: `ComponentRegistry.create("worker", {}, {})` → `model.mu == 400.0`, `model.servers == 1`, `monthly_cost == 40.0`, `base_latency == 0.0`, `forward_classes() == ["write"]`.
  - `test_worker_runs_job_work`: node `{"count": 2, "work": 4}` → `model.mu == 100.0` (400/4 jobs/s per worker); `model.step(200.0)` → `rho == 0.25` (capacity 2×100), `throughput == 200.0`.
  - `test_worker_saturates`: default worker; `step(500.0)` → `rho == 1.25`, `throughput == 400.0` (emits at most capacity, rest becomes backlog).
  - `test_router_wires_job_chain`: `Router.accepts("worker", "write")` true, `Router.accepts("worker", "read")` false; `Router.targets("job", {"q": "queue", "w": "worker"})` has `"q"` first (queue before workers).
- `factory test tests/sim/test_worker.gd` must pass, then the full gate (`make test`, `make lint`). Commit the `.uid` Godot generates next to `worker.gd`.

## Constraints
- Expected size: ~65 changed lines across 4 files (+1 generated .uid). If it's much bigger, stop and report.
- Static types everywhere. `sim/` stays pure (`RefCounted` only). No `randf()`/`randi()`. Tests use exact hand-computed numbers.

## Out of scope
- Reading the job's `work` array from endpoint data (the scalar `work` count on the node is enough today), per-write fees beyond $40/month, autoscaling, level-validator/build-editor support for the new type, tracers.
