## Goal
Create `sim/endpoints.gd`: expand endpoint `work` into per-request-class rates so the App Server's fan-out is a testable function — 1,000 req/s of an endpoint with 3 reads gives 3,000 reads/s (AC3).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:34-63`: endpoint JSON shape (`name`/`share`/`work`), the `work` op examples, the request-class table (`api`/`read`/`write`/`job`/`static`), and "The App Server is where fan-out happens".
- `sim/flow.gd:1-12`: the Flow class — read it to know it exists; do NOT use it here (see Constraints).
- `tests/sim/test_flow.gd:1-13`: GUT test style to copy.

## Do
- Create `sim/endpoints.gd`: `class_name Endpoints`, `extends RefCounted`, doc comment pointing at docs/03 §2. Two static functions:
  - `static func expand(work: Array, rate: float) -> Dictionary`: for each work item, map its `op` to a request class (`"read"`→`"read"`, `"write"`→`"write"`, `"enqueue"`→`"job"`, `"static"`→`"static"`) and add `rate * float(item.get("count", 1))` to that class. Unknown ops (e.g. later `"call"`) are skipped. Return class name -> req/s containing only non-zero classes.
  - `static func expand_all(endpoints: Array, total: float) -> Dictionary`: for each endpoint, `rate = total * float(endpoint.get("share", 0.0))`, then accumulate `expand(endpoint.get("work", []), rate)` into one Dictionary. Do not normalize shares.
- DECIDED (recorded so this is not re-litigated): the return type is a plain `Dictionary` of float rates, not `Flow` — spreading rates over K key buckets is a separate concern (`sim/key_buckets.gd`). `assets`/`kb` on a `static` item describe payload, not fan-out: like every op, it contributes `count` (default 1) requests.
- Godot writes `sim/endpoints.gd.uid` on import — commit it with the script.

## Verify
- New `tests/sim/test_endpoints.gd` (`extends GutTest`), hand-computed numbers:
  - AC3: `expand([{"op": "read", "entity": "posts", "count": 3}], 1000.0)` == `{"read": 3000.0}`.
  - The docs example at total 1000.0 — endpoints: feed share 0.70 work 3 reads; photo share 0.05 work 1 write + 1 enqueue; page load share 0.25 work 1 static — `expand_all` == `{"read": 2100.0, "write": 50.0, "job": 50.0, "static": 250.0}` (sums to 2450.0).
  - Default count 1: `expand([{"op": "write"}], 40.0)` == `{"write": 40.0}`.
  - Unknown op skipped: `expand([{"op": "call", "service": "auth"}], 100.0)` == `{}`.
- `factory test tests/sim/test_endpoints.gd` must pass, then the full gate.

## Constraints
- Expected size: ~65 changed lines across 3 files (endpoints.gd ~30, test ~30, uid). Much bigger → stop and report.
- Pure RefCounted; static types on every var/param/return. No rng — fan-out is a pure function.
- Do not modify `sim/simulator.gd`, `sim/flow.gd` or the docs.

## Out of scope
- Wiring into the simulator (its app→db `amp` unit-cost stays as-is), bucket spread by skew, per-endpoint `api` tracking and tracers, bot traffic, services/`call` ops, CDN handling.
