Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/queue.gd`: new `QueueSim extends ComponentSim` — ack 2 ms (`base_latency = 0.002`), `$30/month`, `_mu` 20000 msg/s per instance (size ignored, like lb), model rebuilt as `NodeModel.new(count, mu, max_backlog)` with `max_backlog` defaulting to 100000, `forward_classes() == ["job"]`. Godot-generated `queue.gd.uid` present for the commit.
- `sim/components/registry.gd`: `"queue"` → `preload("res://sim/components/queue.gd")` in `TYPES`.
- `sim/router.gd`: `"queue": ["job"]` in `ACCEPTS`; `PRIORITY["job"] = ["queue"]`; stale lines 5-6 comment updated (queue wired, cache/worker/cdn/shard router pending).
- `tests/sim/test_queue.gd`: new GUT file (4 tests, exact hand-computed numbers).
## Tests
- `test_queue_registry_defaults`: registry-built queue has mu 20000, max_queue 100000, base_latency 0.002, cost 30, forwards `["job"]`, not a sink.
- `test_queue_acks_buffers_and_limits_emit` (AC1): in 25000 → throughput 20000 (emit capped), backlog 5000 (lag), dropped 0; next tick in 0 → throughput 5000, backlog 0.
- `test_queue_full_drops` (AC2): `{"max_backlog": 100.0}`; in 20150 → backlog 100, dropped 50; full, in 21000 → backlog 100, dropped 1000.
- `test_router_accepts_jobs`: `Router.accepts("queue", "job")` true, `("queue", "read")` false.
- Focused `factory test tests/sim/test_queue.gd` failed before the change (4/4 fail), passes after. Full `factory gate --item 18 --task 1`: PASS.
## Follow-ups
- Packet deviation (test input only, not behavior): `test_queue_full_drops` uses `step(20150.0)`/`step(21000.0)` instead of the packet's literal `step(250.0)`/`step(1000.0)`. The packet's numbers are not satisfiable by the untouched `NodeModel.step`: 250/s under a 20000/s capacity never fills a 100 backlog, and `dropped == 1000` at `step(1000)` requires zero capacity drain, contradicting the packet's own step-1 pair (which pins capacity at 100 — unreachable via the registry since `_mu` is fixed 20000). I kept every expected value in the packet (100/50, then 100/1000) and the node spec, and used rates just over real capacity so the hand-math is exact. If the packet author intended different drop semantics (drop all arrivals while full, ignoring the capacity drain), that is a `NodeModel` behavior change and needs a separate task.
- Out of scope, not done: worker pool (T2), $0.40/M-msg fee, "lag" as a Snapshot field, validator/build-editor support for the `queue` type, router tiers beyond `job`.
