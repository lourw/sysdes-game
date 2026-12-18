Status: done
Gate: PASS (lint, test)
## Changed
- `sim/economy.gd`: added `static func conversion(p95_ms: float, client: Dictionary) -> float` — 1.0 at/under `latency_threshold_ms` (default INF), then linear `1 − conversion_slope × (p95_ms − threshold)` clamped at `conversion_floor` (default 0). Defaults return exactly 1.0.
- `sim/simulator.gd` step(): right after `_model.earn(...)`, `revenue *= Economy.conversion(snap.p95 * 1000.0, _level.get(_CLIENT_KEY, {}))` (kept in a local); sets `snap.conversion = conversion` next to `snap.cash`.
- `sim/snapshot.gd`: `var conversion: float = 1.0` (revenue multiplier this tick, docs/03 §8) + `"conversion"` in `to_dict()`.
- `docs/03-simulation-model.md` §8: one line naming the per-client fields `latency_threshold_ms` (ms), `conversion_slope` (fraction lost per ms above threshold), `conversion_floor` (default 0); absent fields mean conversion 1.0.
- `tests/sim/test_conversion.gd` (+ `.uid`): new test.
## Tests
- `test_conversion_curve` in `tests/sim/test_conversion.gd`: AC1 hand-computed — 1.0 with no fields and exactly at threshold; 0.5 at +50 ms with slope 0.01; 0.0 at +100 ms (floor 0); floored at 0.2 for extreme p95.
- `test_step_multiplies_revenue_by_conversion` in `tests/sim/test_conversion.gd`: through `Simulator.step`, seed 12345, packet's CDN graph; asserts p95 identical across runs, run 1 `snap.conversion == 1.0` (defaults byte-for-byte), run 2 `snap.conversion == maxf(0.5, 1 − 0.02 × p95_ms)`, and cash-delta difference is exactly `(1 − conversion) × revenue` (revenue = delta1 + hand-computed BURN), with run 2 strictly worse and revenue > 0.
- `factory test tests/sim/test_economy.gd` passes unchanged (defaults move no existing numbers); `factory gate --item 32 --task 1` PASS.
## Follow-ups
- Packet's wiring recipe ("level as-is" + `delta2 = delta1 × conversion`) cannot hold: `test_cdn_charged_in_a_run`'s level has no `business_model`, so revenue is 0 and conversion would not move cash at all; and with burn > 0 the invariant only holds after adding burn back. Kept the packet's graph/level, added `"business_model": "ads"` + a tagged endpoint + `revenue_per_view` (shared by both runs) and asserted `delta1 − delta2 = (1 − conversion) × (delta1 + BURN)` with BURN hand-computed from the CDN test (100/600 + 0.076 × 0.08).
- FYI for future packets: a terminal `app` node is not a sink (only cdn/db/cache are), so a client→app graph counts all app throughput as unroutable errors and revenue via `_successful_actions` collapses to ~0 — why the CDN graph had to stay.
