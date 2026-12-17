## Goal
Extend `sim/router.gd` (created by T1) with the even split across healthy same-type nodes (rule 6, docs/03-simulation-model.md:117) and a single entry point `Router.route()`.

## Read first (only these; use the line ranges)
- `sim/router.gd` (whole file, ~35 lines): the T1 result — `accepts()` and `targets()` you build on.
- `docs/03-simulation-model.md:117` (rule 6: split evenly across healthy nodes of the same type) and `:221` (LB "splits evenly across healthy downstream nodes").
- `tests/sim/test_router.gd` (whole file): the tests you extend; keep its style.

## Do
- In `sim/router.gd` add `static func split(ids: Array[String], healthy: Dictionary) -> Dictionary`:
  - an id is healthy unless `healthy` has it with value `false`;
  - return `id -> 1.0 / n` over the healthy ids; unhealthy ids are absent from the result;
  - empty result if `ids` is empty or nothing is healthy.
- Add `static func route(cls: String, downs: Dictionary, healthy: Dictionary) -> Dictionary`:
  `split(targets(cls, downs), healthy)` — target id -> share summing to 1.0, or empty when the class is unroutable.

## Assumptions
- DECIDED: the healthy map is partial — ids it doesn't mention are healthy; crash detection and the 5s LB detection delay stay an events concern (docs/03:221, 254), `split()` just consumes the map it is given.
- DECIDED: a rank group can in principle mix two "accepts-all fallback" types (e.g. `read` with only lb + app downstream); splitting evenly across it is fine — add a one-line comment saying so.

## Verify
- Add to `tests/sim/test_router.gd`, hand-computed with `assert_almost_eq(..., 0.0001)`:
  - `split(["a", "b", "c"], {})` -> each exactly 1/3 (AC2: three healthy replicas share evenly).
  - `split(["a", "b", "c"], {"c": false})` -> a and b 0.5 each, `"c" not in result`.
  - `split(["a"], {"a": false})` -> `{}`.
  - `route("read", {"r1": "replica", "r2": "replica", "db": "db"}, {})` -> r1 and r2 0.5 each, db absent (priority picks the tier, split divides it).
  - `route("write", {"rep0": "replica"}, {})` -> `{}`.
- `factory test tests/sim/test_router.gd` must pass, then the full gate.

## Constraints
- Expected size: ~45 changed lines across 2 files. If it's much bigger, stop and report.
- Static types everywhere; `sim/` stays pure (RefCounted, no randomness — splits are exact fractions, never `randf()`).
- Don't touch: `sim/simulator.gd`, `sim/components/`, `game/`, docs.

## Out of scope
- `unroutable` snapshot recording (T3), health/crash detection itself, weighted or sticky routing, simulator integration.
