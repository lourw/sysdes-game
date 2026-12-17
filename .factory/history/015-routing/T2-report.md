Status: done
Gate: PASS (lint, test)
## Changed
- `sim/router.gd`: added static `split(ids, healthy)` — even `1.0 / n` shares over healthy ids (an id is unhealthy only if the map marks it `false`), unhealthy ids absent, empty result when nothing is healthy; added static `route(cls, downs, healthy)` = `split(targets(cls, downs), healthy)`. One-line comment notes a rank group can mix two accepts-all fallback types and even splitting across it is fine.
- `tests/sim/test_router.gd`: added 5 tests for split/route.
## Tests
- `test_split_evenly_across_healthy`: AC2 — three healthy replicas get exactly 1/3 each.
- `test_split_skips_unhealthy`: unhealthy `c` absent, a/b get 0.5 each.
- `test_split_all_unhealthy_is_empty`: all-unhealthy and empty-input both yield `{}`.
- `test_route_priority_then_split`: `route("read", …)` gives r1/r2 0.5 each, db absent (priority picks tier, split divides it).
- `test_route_unroutable_is_empty`: write to replica-only downstream yields `{}`.
## Follow-ups
- None; unroutable snapshot recording and health detection stay with T3 / events per packet.
