Status: done
Gate: PASS (lint, test)
## Changed
- `sim/snapshot.gd`: added `var endpoint_stats: Dictionary = {}` (endpoint name -> `{"p50","p95","p99","count"}`, seconds, this tick) and `"endpoint_stats"` in `to_dict()`.
- `sim/simulator.gd`: in the step() tracer block, after the headline percentiles, one pass over `snap.tracer_endpoints` groups `snap.tracer_totals` into per-index lists (no re-draw, no tracer-RNG use), then for every endpoint index with ≥1 tracer sets `snap.endpoint_stats[str(ep["name"])] = {"p50","p95","p99","count"}` from `Tracers.percentiles(values)`. Endpoints with zero tracers this tick are omitted; levels without `endpoints` leave the dict empty.
- `tests/sim/test_tracers.gd`: appended the two packet tests.
- `docs/03-simulation-model.md` §6: documented the per-endpoint reporting (docs are source of truth).
## Tests
- `test_endpoint_percentiles` in `tests/sim/test_tracers.gd`: 100 ticks at seed 2024 with feed/post 0.7/0.3 — both keys every tick, counts sum to 200/tick, feed share in [0.65,0.75] and post in [0.25,0.35] over 20000 draws, per-tick p50 ≤ p95 ≤ p99, and each endpoint's mean p99 within 25% of the mean overall p99.
- `test_no_endpoints_no_stats` in `tests/sim/test_tracers.gd`: no `endpoints` key → `endpoint_stats` empty every tick and `to_dict()` carries the key.
## Follow-ups
- Packet arithmetic slip: the prescribed `Tracers.percentiles(values) + {"count": ...}` does not compile in Godot 4 — Dictionary `+` merge was removed (parse error: Invalid operands "Dictionary" and "Dictionary" for "+"). Built the merged dict as an explicit literal instead; same shape and semantics. Packets should not use `+` on Dictionaries.
- The packet's "reuse the `_two_apps` design" refers to the file's `_design()` helper (no `_two_apps` exists); used it as intended.
- Not done (out of scope): per-request-class tracer routing, per-endpoint win targets, UI display.
