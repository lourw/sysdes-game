Status: done
Gate: PASS (lint, test)
## Changed
- `sim/snapshot.gd`: new `Snapshot` (tick, nodes id→NodeModel dict + `healthy`, edges "from>to"→req/s, p99, error_rate, cash, `to_dict()`).
- `sim/simulator.gd`: new `Simulator(design, level, rng_seed)` with `step() -> Snapshot`. One persistent NodeModel per node; clients emit the level curve; each node splits throughput evenly downstream; App→DB edges carry `rate * (read_share + 3*(1-read_share))` units; §9 constants (LB 50k/1ms, App S 300/20ms, DB M 1200/10ms); latency reported as base + wait; p99 = slowest path of (base + 4.6*wait); drops and throughput at non-sink dead-ends count as errors.
- `sim/curve.gd`: new `TrafficCurve.sample()` (linear interp, clamped) — curve sampling moved out per the packet's ~80-line rule (simulator.gd is 94 lines). Class named `TrafficCurve` because `Curve` collides with Godot's built-in `Curve`.
- `tests/sim/test_simulator.gd`: three tests with hand-computed numbers.
- `.uid` files for all three new scripts are present.
## Tests
- `test_one_app_saturates_at_400`: at 400 req/s one App S saturates (rho 4/3), backlog grows 100/tick (300 after 3 ticks), edge app>db = 300*1.2 = 360 units, DB M stays drained.
- `test_two_apps_are_stable_at_400`: LB splits 400 → 200/app (rho 2/3), zero backlogs after 10 ticks, db rho 0.4, error_rate 0.
- `test_snapshot_has_all_metrics`: every node has the NodeModel metrics + healthy, latency = base + wait, all five edges present, p99 ≈ 0.0642 s (hand-computed slowest path), error_rate and cash present, `to_dict()` mirrors the fields.
## Follow-ups
- AC1 wording "backlog grows at 400 req/s" read as "at 400 req/s load the backlog grows"; with a 300 req/s server the growth is 100/s (NodeModel math), which the test asserts exactly. Flag if a different reading was intended.
- `cash` is just `level.cash` (default 0); the economy (revenue/cost/debt) is a later task.
- p99 is the packet's placeholder formula, not the docs' 200-tracer method (docs §6); the doc may eventually note the placeholder. Topo order is computed once in `_init`; recompute-on-graph-change comes with player actions.
- `_rng` is seeded from `rng_seed` but unused (no noise yet); curve noise comes later.
