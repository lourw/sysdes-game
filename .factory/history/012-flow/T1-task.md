## Goal
Add `Flow`, a pure value type carrying per-class, per-key-bucket request rates, with `add`, `scale`, `split`, `filter_*` and `sum` (AC1).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:73-81`: the exact `Flow` shape — `rates: Dictionary`, class -> `PackedFloat32Array` of size K; all ops O(classes x K).
- `sim/curve.gd:1-19`: file pattern to copy — `class_name`, `extends RefCounted`, doc comment, static types.
- `tests/sim/test_design.gd:1-22`: GUT test style to copy (`extends GutTest`, hand-computed asserts).

## Do
- Create `sim/flow.gd`:
  - `class_name Flow`, `extends RefCounted`, `const K: int = 16`.
  - `var rates: Dictionary = {}` — class name (String) -> PackedFloat32Array of size K (req/s per bucket). Public; tests build flows by assigning arrays directly.
  - Methods (statically typed, no others, default constructor only):
    - `sum() -> float` — total rate over all classes and buckets.
    - `scale(factor: float) -> void` — multiply every rate in place.
    - `add(other: Flow) -> void` — add other's rates into self per class; if a class is missing in self, insert a copy of other's array (self's new total = old self + other).
    - `split(shares: PackedFloat32Array) -> Array[Flow]` — one new Flow per share, each holding self's rates x share; must not mutate self.
    - `filter_classes(classes: Array) -> Flow` — new Flow with deep copies of only those classes; must not mutate self.
    - `filter_bucket(bucket: int) -> Flow` — new Flow where every class keeps only `bucket`'s rate (others 0.0); must not mutate self.
- PackedFloat32Array assignment copies values — rely on that instead of writing a copy helper.

## Verify
- Add `tests/sim/test_flow.gd` (hand-computed, float32-safe numbers):
  - `test_scale_conserves`: flow with `"api" = PackedFloat32Array([100, 50, 25, 25, 0...])` (sum 200) and `"read" = PackedFloat32Array([60, 40, 0...])` (sum 100); `sum() == 300.0`; after `scale(0.25)`, `sum() == 75.0`.
  - `test_add_conserves`: `a.add(b)`; `a.sum()` == a-before + b-before (assert exact hand value); a class only in `b` now present in `a`.
  - `test_split_conserves`: `split(PackedFloat32Array([0.5, 0.3, 0.2]))` -> 3 flows whose sums add to the original (`assert_almost_eq(..., 1e-2)`); original `sum()` unchanged.
  - `test_filter_conserves`: `filter_classes(["api"]).sum() + filter_classes(["read"]).sum() == sum()` (hand value); `filter_bucket(0)` sums to the hand-computed bucket-0 column; self unchanged after both filters.
- `factory test tests/sim/test_flow.gd` must pass, then the full gate.

## Constraints
- Expected size: ~50 lines `sim/flow.gd` + ~50 lines the test. Much bigger -> stop and report.
- `sim/` is pure: `RefCounted` only, no Node/SceneTree/`res://game`. Static types everywhere.
- Commit the Godot-generated `.uid` files for both new scripts.

## Out of scope
- Wiring `Flow` into `Simulator`, `Snapshot` or `NodeModel` — this task only adds the type.
- Interpreting keys ("api" per endpoint, "static" single bucket) — callers decide later.
- Zipf weights (`sim/key_buckets.gd` is a separate task).
