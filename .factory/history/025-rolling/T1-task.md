## Goal
Add `sim/release.gd`: a `Release` (RefCounted) describing a deployable change with a
performance effect — "v2.1 cuts CPU per request by 30%" (docs/02:138) — plus its unit
test. Deploys (T2/T3) apply a Release when they finish; nothing wires it in here.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:185`: capacity C = servers × μ; μ is req/s per server.
- `docs/02-core-loop.md:134-140`: what a performance release is.
- `sim/node_model.gd:1-21` (`mu`, `_init`): the field a Release changes.
- `tests/sim/test_operations.gd:1-17`: GUT test style to copy.

## Do
Create `sim/release.gd` with `class_name Release extends RefCounted`:
- `var release_name: String = ""` and `var cpu_reduction: float = 0.0` (0.3 = 30% less CPU per request).
- `func _init(p_name: String = "", p_cpu_reduction: float = 0.0) -> void` assigning both.
- `static func from_dict(d: Dictionary) -> Release` — reads keys `"name"` and
  `"cpu_reduction"` (defaults `""` and `0.0`); this is the shape a deploy action's
  `"release"` key will carry.
- `func mu_multiplier() -> float: return 1.0 / (1.0 - cpu_reduction)`
- `func apply_to(model: NodeModel) -> void` — `model.mu *= mu_multiplier()`.
Class comment states the math: per-request CPU time scales by (1 − reduction), so the
per-server service rate μ scales by its reciprocal (docs/03:185).

## Verify
Create `tests/sim/test_release.gd` (extends GutTest), hand-computed numbers:
- `test_mu_multiplier`: `Release.new("v2.1", 0.3).mu_multiplier()` ≈ 1.0/0.7 ≈ 1.4285714
  (assert_almost_eq, tolerance 0.0001).
- `test_apply_to_model`: `var m := NodeModel.new(2, 7.0)`;
  `Release.new("v2.1", 0.3).apply_to(m)`; assert `m.mu == 10.0` (7.0/0.7 is exact);
  then `m.step(10.0)["rho"]` ≈ 0.5 (capacity 2 × 10 = 20).
- `test_from_dict`: `Release.from_dict({})` → `release_name == ""`, `cpu_reduction == 0.0`,
  and `apply_to` leaves `mu` unchanged (multiplier 1.0);
  `Release.from_dict({"name": "v2.1", "cpu_reduction": 0.3})` round-trips both fields.
- `factory test tests/sim/test_release.gd` must pass, then the full gate.

## Constraints
- Expected size: ~30 lines in `sim/release.gd` + ~35 lines of test. If much bigger, stop.
- Static types everywhere; `sim/` stays pure (RefCounted only, no Node, no global rand).
- The build's `godot --headless --import` generates `sim/release.gd.uid`; commit it with the script.

## Out of scope
- No edits to `sim/simulator.gd`, `sim/operations/`, snapshot or level parsing — wiring is T2/T3.
- No validation of `cpu_reduction` (values ≥ 1 are a level-authoring bug).
- No bad-release/error_rate support (that's the events system, docs/03:264).

## Assumptions
- DECIDED: μ scales by 1/(1 − reduction) — service time per request × 0.7 — the physically
  correct reading of "30% less CPU per request"; a flat μ × 1.3 would overstate the gain.
- DECIDED: field named `release_name`, not `name`, to avoid shadowing Object naming.
