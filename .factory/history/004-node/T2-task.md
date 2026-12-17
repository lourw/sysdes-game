## Goal
Overload builds a backlog that drains later, and a full queue drops requests.
## Read first
- `docs/03-simulation-model.md:178-210`
- `sim/node_model.gd`
## Do
- Keep `backlog` in requests across steps: add `(rate - C) * dt`, clamp to `[0, max_queue]`. Overflow divided by dt is the `dropped` rate.
- Overloaded (backlog > 0 or rho >= 1): `wait = backlog / C`.
- `throughput = min(rate + drained / dt, C)`.
## Verify
In `tests/sim/test_node_model.gd`:
- `test_overload_grows_backlog`: c=1, mu=100, rate=150 gives backlog 50 then 100, throughput 100, wait 0.5 then 1.0
- `test_backlog_drains`: then rate=50 gives backlog 50, throughput 100
- `test_full_queue_drops`: max_queue=20, rate=150 gives backlog 20, dropped 30
## Constraints
- ~60 lines across 2 files.
