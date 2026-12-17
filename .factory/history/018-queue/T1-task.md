## Goal
Add the Queue component to the sim (`sim/components/queue.gd`): it acks in ~2 ms, buffers backlog, emits at most its capacity downstream (backlog = "lag"), and drops when the backlog is full (docs/03 §5 line 229, §9 line 335).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:229` + `:335` (Queue row): the behavior and the starting numbers — 20,000 msg/s per instance, 100k max backlog, 2 ms ack, $30/month.
- `sim/node_model.gd:1-63`: `NodeModel.new(servers, mu, max_queue)` + `step(rate, dt=1.0)` already do backlog, capacity-limited `throughput`, and `dropped` overflow. Do NOT change this file.
- `sim/components/component_sim.gd:1-39`: base contract (`_init` builds `model` from `count` × `_mu(node)`).
- `sim/components/db_sim.gd`: pattern to copy for a subclass (override `_init`, `_mu`).
- `sim/components/registry.gd:6-12` (`TYPES`): where the type string is registered.
- `sim/router.gd:4-26` (`PRIORITY`, `ACCEPTS`) and `:11` (`"job": []`): where `queue` gets wired into routing.
- `tests/sim/test_components.gd:45-53`: GUT style to copy (registry create + hand-computed `model.step`).

## Do
- Create `sim/components/queue.gd`: `class_name QueueSim extends ComponentSim` (no `.uid` by hand — Godot writes it).
  - `_init(node, level)`: `super(node, level)`; `base_latency = 0.002` (the ack); `monthly_cost = 30.0`; then replace the model so the backlog is finite: `model = NodeModel.new(int(node.get("count", 1)), _mu(node), float(node.get("max_backlog", 100000.0)))`.
  - `_mu(node) -> float`: 20000.0 (msg/s per instance; size is ignored, like lb).
  - `forward_classes() -> Array[String]`: `["job"]` (the queue emits jobs downstream).
- `sim/components/registry.gd`: add `"queue": preload("res://sim/components/queue.gd"),` to `TYPES`.
- `sim/router.gd`: add `"queue": ["job"],` to `ACCEPTS`; set `PRIORITY["job"]` to `["queue"]`; update the now-stale comment at lines 5-6 (queue/worker tiers are being added; cdn/shard router still are not).
- Do NOT touch `sim/level_validator.gd`, `sim/simulator.gd`, `game/`, or docs (docs already state this behavior).

## Verify
- Add `tests/sim/test_queue.gd` (extends GutTest), hand-computed:
  - `test_queue_registry_defaults`: `ComponentRegistry.create("queue", {}, {})` → `model.mu == 20000.0`, `model.max_queue == 100000.0`, `base_latency == 0.002`, `monthly_cost == 30.0`, `forward_classes() == ["job"]`, `is_sink() == false`.
  - `test_queue_acks_buffers_and_limits_emit` (AC1): queue alone; `step(25000.0)` → `throughput == 20000.0` (emit capped at capacity), `backlog == 5000.0`, `dropped == 0.0`; then `step(0.0)` → `throughput == 5000.0` (drain), `backlog == 0.0`.
  - `test_queue_full_drops` (AC2): node `{"max_backlog": 100.0}`; `step(250.0)` → `backlog == 100.0`, `dropped == 50.0`; then `step(1000.0)` with the queue full → `backlog == 100.0`, `dropped == 1000.0`.
  - `test_router_accepts_jobs`: `Router.accepts("queue", "job")` true, `Router.accepts("queue", "read")` false.
- `factory test tests/sim/test_queue.gd` must pass, then the full gate (`make test`, `make lint`). Commit the `.uid` Godot generates next to `queue.gd`.

## Constraints
- Expected size: ~95 changed lines across 4 files (+1 generated .uid). If it's much bigger, stop and report.
- Static types everywhere. `sim/` stays pure: `RefCounted` only, no Node/SceneTree/`res://game`. No `randf()`/`randi()`.
- Tests use exact hand-computed numbers, not ranges.

## Out of scope
- The worker pool (T2), per-message fees ($0.40/M msgs), "lag" as a new Snapshot field, level-validator/build-editor support for the new type, router tiers beyond `job`.
