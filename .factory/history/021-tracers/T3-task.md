## Goal
Report p50, p95 and p99 per endpoint each tick by grouping that tick's tracer totals by the endpoint index each tracer drew in T1. Completes AC2's "per endpoint" half.

## Read first (only these; use the line ranges)
- `sim/simulator.gd` step() tracer block (added by T4, after `_backward_pass`): where `Tracers.sample(...)` results are stored on the snapshot; `_level.get("endpoints", [])` is already passed in.
- `sim/tracers.gd`: `Tracers.percentiles(vals)` from T2; the returned `"endpoints"` array maps tracer index → endpoint index (`-1` = none).
- `sim/level_validator.gd:101-116`: endpoint shape — required `"name"` (non-empty String) and `"share"` (0..1).
- `sim/endpoints.gd:23-32`: how existing code reads `share`.
- `sim/snapshot.gd`: fields + `to_dict()`.

## Do
- `sim/snapshot.gd`: add `var endpoint_stats: Dictionary = {}` — endpoint name -> `{"p50", "p95", "p99", "count"}` for the tick (seconds) — and add `"endpoint_stats": endpoint_stats` to `to_dict()`.
- `sim/simulator.gd`: in the tracer block, when the level has endpoints, collect per-index lists of tracer totals and, for every endpoint index with at least one tracer, set `snap.endpoint_stats[str(ep["name"])] = Tracers.percentiles(values) + {"count": values.size()}` (build a new Dictionary, don't mutate the one percentiles returns). Endpoints with no tracers this tick are omitted.
- Keep the grouping cheap: one pass over the tracer arrays; no sorting per endpoint beyond what `percentiles()` does.

## Verify
Append to `tests/sim/test_tracers.gd` (reuse the `_two_apps` design and the T1 helpers):
1. `test_endpoint_percentiles`: level = LEVEL plus `"endpoints": [{"name": "feed", "share": 0.7}, {"name": "post", "share": 0.3}]`, seed 2024; step 100 ticks. Assert every tick has both keys; summing `count` over ticks, feed's share is in `[0.65, 0.75]` and post's in `[0.25, 0.35]` (20000 draws, σ ≈ 0.3%); each endpoint's per-tick `p50 <= p95 <= p99`; the average per-tick p99 of each endpoint is within 25% of the average overall `snap.p99` (same graph, so statistically equal).
2. `test_no_endpoints_no_stats`: same design without an `endpoints` key → `snap.endpoint_stats` is empty every tick, and `to_dict()["endpoint_stats"]` exists.
`factory test tests/sim/test_tracers.gd` must pass, then the full gate.

## Constraints
- Expected size: ~50 changed lines across 3 files. Stop and report if much bigger.
- Endpoint attribution already happened at sample time (T1) — do not re-draw here; grouping must not consume the tracer RNG.
- Don't touch: `game/`, `sim/slice_result.gd`, the tracer walk, `sim/endpoints.gd`.

## Out of scope
- Routing tracers per request class (endpoints all share the graph in the MVP; their numbers match by design). Per-endpoint win targets, UI display, and per-client percentiles.
