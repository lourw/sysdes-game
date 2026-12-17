## Goal
Create `sim/router.gd`: a pure static class that picks which downstream nodes receive each request class, per the routing rules in docs/03-simulation-model.md §3 (105-119). This task adds the router and its unit tests only — the tick loop stays scalar.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:105-119`: the routing rules (per-class priority chains, even split, `unroutable`).
- `docs/03-simulation-model.md:218-231`: component table "Accepts" column (client —, lb all, app all, db `read`+`write`, replica `read`).
- `sim/components/registry.gd:6-12`: the only type strings that exist today: `client`, `lb`, `app`, `db`, `replica`.
- `tests/sim/test_endpoints.gd:1-38`: GUT test style to copy (`extends GutTest`, hand-computed asserts).

## Do
- Create `sim/router.gd`: `class_name Router` / `extends RefCounted`, static functions only, static types everywhere.
- `const PRIORITY := {"api": ["lb", "app"], "read": ["replica", "db"], "write": ["db"], "job": [], "static": ["app"]}` — tier lists in documented priority order (rule 1: LB → App; rule 2 no-cache: Replica → DB; rule 3: DB; rule 4: Queue → Workers, neither exists yet so empty; rule 5: CDN absent, so App).
- `const ACCEPTS := {"client": [], "lb": ["api", "read", "write", "job", "static"], "app": ["api", "read", "write", "job", "static"], "db": ["read", "write"], "replica": ["read"]}`.
- `static func accepts(type_name: String, cls: String) -> bool`: membership in ACCEPTS; unknown type accepts nothing.
- `static func targets(cls: String, downs: Dictionary) -> Array[String]` (`downs`: target id -> type string): rank every accepting id by its index in `PRIORITY[cls]`; an accepting type not in the chain ranks after all chain types. Return the ids of the lowest rank in input order; empty Array if nothing accepts.
- Add a 3-4 line note to docs/03-simulation-model.md §3 right after line 119 recording the interpretation below (docs are the source of truth).

## Assumptions
- DECIDED: "priority applies" = the highest-priority tier present gets all the traffic; classes are never split across different types ("Read Replica → DB Primary" = replica preferred, DB the fallback).
- DECIDED: an "accepts all" type not named in the class's chain (e.g. App for `read`) is used only when no chain type is present — this keeps `lb -> app` forwarding of reads working.
- DECIDED: PRIORITY/ACCEPTS list only the five existing type strings; tiers for cache/queue/worker/cdn/shard router are added when those components exist.

## Verify
- Add `tests/sim/test_router.gd` (`extends GutTest`), hand-computed, using `assert_array_eq`:
  - accepts: `("replica", "read")` true, `("replica", "write")` false, `("client", "api")` false, `("lb", "job")` true.
  - `targets("read", {"db": "db", "rep0": "replica"}) == ["rep0"]` (replica outranks db)
  - `targets("write", {"rep0": "replica", "db": "db"}) == ["db"]` (replica never takes writes)
  - `targets("write", {"rep0": "replica"}) == []` (nowhere to go)
  - `targets("api", {"app0": "app", "lb0": "lb"}) == ["lb0"]`
  - `targets("read", {"app0": "app"}) == ["app0"]` (accepts-all fallback)
  - `targets("static", {"app0": "app"}) == ["app0"]`
  - `targets("read", {"r1": "replica", "r2": "replica"}) == ["r1", "r2"]` (input order inside a tier)
- `factory test tests/sim/test_router.gd` must pass, then the full gate (`factory test`, `factory gate`).

## Constraints
- Expected size: ~95 changed lines across 4 files (router.gd ~35, test_router.gd ~50, docs note ~5) plus the `.gd.uid` files Godot generates — commit those too. If it's much bigger, stop and report.
- `sim/` is pure: RefCounted only, no Node/SceneTree, no randomness.
- Don't touch: `sim/simulator.gd`, `sim/components/`, `game/`, `sim/flow.gd`.

## Out of scope
- Even split across healthy nodes (T2), `unroutable` snapshot recording (T3), any simulator integration (the tick loop is scalar; classes flow later), cache-aside/read-through miss splits, CDN/Queue/WAF component types.
