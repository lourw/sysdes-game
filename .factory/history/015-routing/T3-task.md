## Goal
Put per-class `unroutable` feedback on the snapshot node entries: every forwarding node lists the request classes that have no accepting downstream this tick (docs/03-simulation-model.md:119 — "your writes have nowhere to go").

## Read first (only these; use the line ranges)
- `sim/router.gd` (whole file, T1+T2 result): call `targets(cls, downs)` per class.
- `sim/components/component_sim.gd:1-35`: the shared contract; line 5 notes the sim loop calls methods, never type strings — add a method instead of switching on `type`.
- `sim/simulator.gd:96-113`: the forwarding loop. Record after `var downs: Array[String] = _design.downstream(id)` (line 104), before the empty-downs `continue`, so a node with zero downstream still records.
- `tests/sim/test_simulator.gd:1-33`: `_one_app()`/`_two_apps()` helpers — copy that design-building style; `LEVEL` const is at line 7.

## Do
- `sim/router.gd`: add `const CLASSES := ["api", "read", "write", "job", "static"]` and `static func unroutable(classes: Array[String], downs: Dictionary) -> Array[String]` returning the classes whose `targets(cls, downs)` is empty, in input order.
- `sim/components/component_sim.gd`: add `func forward_classes() -> Array[String]: return []` (sinks forward nothing).
- Overrides: `client_sim.gd` returns `["api"]` (fan-out happens at the App, sim/endpoints.gd:4-7); `lb_sim.gd` returns `Router.CLASSES`; `app_sim.gd` returns `["api", "read", "write", "job"]`.
- `sim/simulator.gd`: in the forwarding loop, when `sim.forward_classes()` is non-empty, build `downs -> str(_design.nodes[d]["type"])` and set `res["unroutable"] = Router.unroutable(sim.forward_classes(), downs_types)`. Leave the existing scalar error counting (lines 105-108 and 146-148) exactly as it is.

## Assumptions
- DECIDED: App omits `static` from `forward_classes()` — it "Serves `static` itself if there's no CDN" (docs/03-simulation-model.md:222), so the App absorbs static rather than reporting it unroutable.
- DECIDED: `unroutable` is recorded on `snap.nodes[id]` only for forwarding nodes (client/lb/app); sinks get no key. `Snapshot.to_dict()` already ships `nodes`, so `sim/snapshot.gd` needs no change.

## Verify
- Add to `tests/sim/test_router.gd`: `assert_array_eq(Router.unroutable(["api", "read", "write", "job"], {"rep0": "replica"}), ["api", "write", "job"])`.
- Add to `tests/sim/test_simulator.gd` (hand-computed):
  - Design client -> app -> rep0 (`d.add_node("rep0", "replica", {"size": "S"})`, edge app->rep0), `LEVEL`, seed 12345; `step()` once: `assert_array_eq(s.nodes["app"]["unroutable"], ["api", "write", "job"])` (only `read` has an accepting target) and `assert_array_eq(s.nodes["client"]["unroutable"], [])` (api reaches the app).
  - Design client -> lb (lb has no downstream), `step()` once: lb's `unroutable` is all of `Router.CLASSES` in order.
  - Sinks record nothing: `assert_false(s.nodes["rep0"].has("unroutable"))`.
- `factory test tests/sim/test_router.gd` and `factory test tests/sim/test_simulator.gd` must pass, then the full gate (`factory test`, `factory gate`).

## Constraints
- Expected size: ~70 changed lines across 7 files (router +10, component_sim +4, three component overrides +3 each, simulator +7, tests +30). If it's much bigger, stop and report.
- Do not change `error_rate`, cash, `snap.edges`, or the scalar forwarding behavior; this task only adds a snapshot field.
- Static types everywhere; `sim/` stays pure.

## Out of scope
- Feeding unroutable classes into `error_rate`/cash — needs per-class rates in the tick loop (later item); the scalar count of zero-downstream nodes stays.
- UI display of the message, cache-aside DB fallback, typed-port build validation.
