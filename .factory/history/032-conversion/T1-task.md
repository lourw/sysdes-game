## Goal
Make latency cost money: multiply this tick's revenue by a conversion factor that is 1.0 while p95 stays at or under a per-client latency threshold, then falls linearly to a floor (AC1). Defaults (no client fields) must keep today's revenue byte-for-byte.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:308-320` (§8 settle): where conversion plugs in.
- `docs/02-core-loop.md:77-92`: "per-client latency threshold", the curve, "costs less money now" (not churn).
- `sim/simulator.gd:470-473` (snap.p95 is set, seconds), `:493-514` (earn → settle → snap.cash; insert here), `:39-41` (level `client` dict is read via `level.get(_CLIENT_KEY, {})`).
- `sim/economy.gd:1-25`: where the pure curve function goes.
- `sim/snapshot.gd` (whole, 39 lines): add a `conversion` var and to_dict entry.
- `tests/sim/test_economy.gd:36-53` (`test_cdn_charged_in_a_run`): graph + level-dict + cash-delta style to copy.
- `tests/sim/test_patch_deadline.gd:1-44`: exact tolerance and level-dict style for the wiring test.

## Do
- `sim/economy.gd`: add
  `static func conversion(p95_ms: float, client: Dictionary) -> float`
  - `threshold_ms = float(client.get("latency_threshold_ms", INF))`; if `p95_ms <= threshold_ms` return `1.0`
  - otherwise return `maxf(float(client.get("conversion_floor", 0.0)), 1.0 - float(client.get("conversion_slope", 0.0)) * (p95_ms - threshold_ms))`
  - static types everywhere.
- `sim/simulator.gd` step(): right after the `var revenue: float = _model.earn(...)` block (498-499), multiply: `revenue *= Economy.conversion(snap.p95 * 1000.0, level.get(_CLIENT_KEY, {}))`. Use the same local `level` (or `_level`) the surrounding code already has; p95 is already on `snap` at this point. Conversion applies to the whole revenue including subscription payouts (docs/03 shows it as an `earn` argument).
- `sim/snapshot.gd`: `var conversion: float = 1.0` (comment: revenue multiplier this tick, docs/03 §8) and add `"conversion": conversion` to `to_dict()`.
- `sim/simulator.gd`: near `snap.cash = _econ.cash` (514), set `snap.conversion = <the factor computed above>` (keep it in a local).
- `docs/03-simulation-model.md` §8 (308-320): add one line naming the per-client fields: `latency_threshold_ms` (ms), `conversion_slope` (fraction lost per ms above threshold), `conversion_floor` (default 0); absent fields mean conversion 1.0. Doc edit required (docs are source of truth).

DECIDED: params live in the level's `client` dict (docs/02:79 says "per-client"), in ms, with defaults threshold=INF/slope=0/floor=0.
DECIDED: expose the factor on `Snapshot.conversion` — the UI reads only snapshots; star scoring does not consume it yet.

## Verify
- New file `tests/sim/test_conversion.gd`:
  1. Curve, hand-computed (this is AC1):
     `Economy.conversion(120.0, {})` == 1.0;
     `Economy.conversion(150.0, {"latency_threshold_ms": 100.0, "conversion_slope": 0.01})` == 0.5;
     `Economy.conversion(200.0, {"latency_threshold_ms": 100.0, "conversion_slope": 0.01})` == 0.0 (floor 0);
     `Economy.conversion(10000.0, {"latency_threshold_ms": 100.0, "conversion_slope": 0.01, "conversion_floor": 0.2})` == 0.2;
     `Economy.conversion(100.0, {"latency_threshold_ms": 100.0})` == 1.0 (exactly at threshold).
  2. Wiring through `Simulator.step` (copy the graph/level from `test_cdn_charged_in_a_run`, seed 12345 both runs): run once with the level as-is, once with `"client": {"latency_threshold_ms": 0.0, "conversion_slope": 0.02, "conversion_floor": 0.5}` added. Same seed ⇒ same p95; assert the second run's `snap.conversion` equals `maxf(0.5, 1.0 - 0.02 * (first.p95 * 1000.0))` and that the per-tick cash delta differs from the first run by exactly `(1 - conversion) * first_cash_delta` (burn is identical in both runs, so delta2 = delta1 × conversion). Tolerance 1e-4 like the patch-deadline test.
- `factory test tests/sim/test_conversion.gd`, then `factory test tests/sim/test_economy.gd` (defaults must not move existing numbers), then `factory gate`.

## Constraints
- Expected size: ~45 changed lines across 5 files + new test. If much bigger, stop and report.
- `sim/` stays pure RefCounted; no global `randf`/`randi`; static types everywhere.
- Godot writes a `.uid` next to new scripts — commit `tests/sim/test_conversion.gd.uid` too (make targets import).
- Don't touch: `sim/business_models.gd`, `game/`, `sim/level_validator.gd`, the debt logic (T2).

## Out of scope
- Debt event / `was_in_debt` flag (T2 owns it).
- Star scoring, per-endpoint conversion, churn, SLA penalties.
- Adding client fields to `data/levels/sourdough_slice.json` (defaults keep it unchanged).
- LevelValidator checks for the new client fields (validator validates known fields only).
