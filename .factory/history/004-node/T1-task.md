## Goal
`NodeModel` gives utilization, wait and latency for a stable pool.
## Read first
- `docs/03-simulation-model.md:178-210`
## Do
- `sim/node_model.gd`: `class_name NodeModel extends RefCounted`, `_init(servers: int, mu: float, max_queue: float = INF)`.
- `func step(rate: float, dt: float = 1.0) -> Dictionary` with keys `rate, rho, backlog, wait, latency, dropped, throughput`.
- `wait = service * pow(rho, sqrt(2.0 * (c + 1)) - 1.0) / (c * (1.0 - rho))`. Clamp rho to 0.99 inside the formula only.
- Zero capacity returns zero throughput, drops the whole rate, and never divides by zero.
## Verify
Add `tests/sim/test_node_model.gd`:
- `test_single_server_half_load`: c=1, mu=100, rate=50 gives wait 0.0100, latency 0.0200
- `test_two_servers_at_80_percent`: c=2, mu=100, rate=160 gives wait 0.0181 (within 1%)
- `test_zero_capacity_has_no_nan`
## Constraints
- ~70 lines across 2 files. Static types everywhere. Backlog and drops come in T2.
