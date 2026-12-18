## Goal
LB health checks (docs/03:223): a load balancer keeps sending traffic to a dead downstream for a 5 s detection delay — those requests error — then routes around it until it is healthy again. "Dead" means the crash-event capacity scale of T1 is 0 on that downstream.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:223`: the Load Balancer row — "Health checks remove a failed node after a detection delay (default 5s), and traffic sent to it before then errors out."
- `sim/components/lb_sim.gd:1-18`: the whole file (today an LB has no `outbound_shares`, so the simulator's default even split applies).
- `sim/components/app_sim.gd:35-56`: pattern for `outbound_shares` — returning `{}` means "use the default even split"; explicit entries carry the per-target fraction.
- `sim/simulator.gd:126-139`: how shares are consumed (`shares.has(d)` → use it, else `edge_multiplier / downs.size()`).
- `sim/simulator.gd:90-93` (as of T1): the events pre-pass sets `model.capacity_scale` on every node before the forward loop — that is the "dead" signal, already fresh when the LB routes.
- `tests/sim/test_simulator.gd:20-33`: `_two_apps()` design (client→lb→app0/app1→db) to copy.

## Do
1. Add a `tick: int` parameter (last) to `outbound_shares` everywhere — GDScript overrides must match arity exactly:
   - `sim/components/component_sim.gd:56` → `func outbound_shares(_downs: Array[String], _sims: Dictionary, _tick: int) -> Dictionary:`
   - `sim/components/app_sim.gd:35` → same addition (`_tick: int`), body unchanged.
   - `sim/components/cache_sim.gd:84` → same addition (`_tick: int`), body unchanged.
   - `sim/simulator.gd:126` → `sim.outbound_shares(downs, _sims, snap.tick)`.
2. `sim/components/lb_sim.gd`: add
   - `const HEALTH_CHECK_DELAY := 5  # seconds a failure must persist before removal, docs/03:223`
   - `var _failed_at: Dictionary = {}  # downstream id -> first tick seen dead`
   - `func outbound_shares(downs: Array[String], sims: Dictionary, tick: int) -> Dictionary:` — for each `d`: if `(sims[d] as ComponentSim).model.capacity_scale <= 0.0`, record `_failed_at[d] = tick` if absent, and if `tick - int(_failed_at[d]) >= HEALTH_CHECK_DELAY` skip it; otherwise (healthy) `_failed_at.erase(d)`. If nothing was skipped, `return {}` (default even split, unchanged behavior). If everything was skipped, also `return {}` — nowhere healthy to route, errors keep flowing (least-surprising fallback, mirrors "all replicas down degrades, never errors" in `test_replica.gd`). Else return a Dictionary with `1.0 / healthy.size()` for each healthy target and `0.0` for each skipped one.

Use tabs, static types everywhere.

## Verify
- New `tests/sim/test_lb_health.gd`: `LEVEL = {"curve": [[0, 100.0], [300, 100.0]], "read_share": 1.0, "events": [{"kind": "crash", "node": "app1", "at": 0, "duration": 30}]}`; design = `_two_apps()` pattern (client→lb→app0/app1 both size S, each →db M). Hand-computed: LB splits 100 evenly, app1 drops its 50 while it gets traffic.
  - Ticks 0-4: `s.edges["lb>app1"] == 50.0` (still sending) and `s.error_rate == 0.5` (50 drops / 100 emitted).
  - Tick 5: `s.edges["lb>app1"] == 0.0`, `s.edges["lb>app0"] == 100.0`, `s.error_rate == 0.0` (app0 capacity 300 handles 100).
  - Tick 29: `s.edges["lb>app1"] == 0.0` (crash still active).
  - Tick 30 (window end, capacity_scale back to 1.0): `s.edges["lb>app1"] == 50.0` — rejoins rotation immediately.
- `factory test tests/sim/test_lb_health.gd` must pass, then the full gate (`make test`, `make lint`). Existing tests must stay green — the signature change is mechanical; no behavior change for App/Cache shares.
- Commit the new `tests/sim/test_lb_health.gd.uid`.

## Constraints
- Expected size: ~40 changed lines across 5 files + ~35 test lines. Much bigger → stop and report.
- `sim/` stays pure RefCounted; static types everywhere.
- Don't touch: `app_sim.gd`/`cache_sim.gd` share logic beyond the parameter, `node_model.gd`, `events.gd`.

## Out of scope
- Health checks on the App tier (cache-aside bypass already exists in `app_sim.gd:52`).
- Recovery delay or flapping logic — a node rejoins the rotation on the first healthy tick.
- Per-node configurable detection delay; `HEALTH_CHECK_DELAY` is a const.
- `res["healthy"]` in the snapshot (simulator.gd:111) — leave it.
