## Goal
A first `Simulator` that moves rates from client to DB each tick.
## Read first
- `docs/03-simulation-model.md:160-176`: per-tick order
- `docs/03-simulation-model.md:317-337`: placeholder numbers
- `sim/node_model.gd`, `sim/design.gd`
## Do
- `sim/snapshot.gd`: `class_name Snapshot extends RefCounted`: `tick`, `nodes` (id to the NodeModel dict plus `healthy`), `edges` ("from>to" to req/s), `p99`, `error_rate`, `cash`, and `to_dict()`.
- `sim/simulator.gd`: `class_name Simulator extends RefCounted`, `_init(design, level: Dictionary, rng_seed: int)`, `step() -> Snapshot`. Keep one NodeModel per node.
- Level keys used: `curve` ([[tick, rate], ...], linear interpolation), `read_share`.
- Client emits the curve. Each node splits throughput evenly over its downstream nodes. App sends DB units = `rate * (read_share + 3 * (1 - read_share))`.
- Constants: LB 50000 req/s, 1 ms; App S 300 req/s; DB M 1200 units/s. App base latency is 20 ms and DB 10 ms: report latency as base latency + wait.
- p99 = sum over the path of (base latency + 4.6 * wait), using the slowest branch. Traffic with no downstream, and drops, count as errors.
## Verify
Add `tests/sim/test_simulator.gd`: `test_one_app_saturates_at_400`, `test_two_apps_are_stable_at_400`, `test_snapshot_has_all_metrics`.
## Constraints
- ~80 lines plus tests. If it runs much over, move curve sampling to `sim/curve.gd`.
