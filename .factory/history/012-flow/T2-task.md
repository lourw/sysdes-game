## Goal
Add `KeyBuckets.weights(skew)`: Zipf-like popularity weights over K key buckets so hot-key and caching behavior can be derived from level skew (AC2).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:65-71`: the spec — K = 16, bucket 0 hottest, skew 0 uniform, skew 1 typical, skew 2+ hot key.
- `sim/curve.gd:1-19`: file pattern to copy — `class_name`, `extends RefCounted`, one static function, static types.
- `tests/sim/test_design.gd:1-22`: GUT test style to copy.

## Do
- Create `sim/key_buckets.gd`:
  - `class_name KeyBuckets`, `extends RefCounted`.
  - `const K: int = 16`.
  - `static func weights(skew: float) -> PackedFloat32Array`:
    - `w[i] = (i + 1) ^ (-skew)` unnormalized, then divide every entry by the sum, so weights sum to 1.
    - No special case for `skew == 0.0`: `(i + 1) ^ 0.0 == 1.0`, so the general formula already yields exactly `1.0 / K` per bucket.
    - Bucket 0 is hottest by construction (largest unnormalized weight).
  - One function only; no bucket assignment, no RNG, no per-endpoint logic.

## Verify
- Add `tests/sim/test_key_buckets.gd` (hand-computed; use `assert_almost_eq` with tolerance 1e-5 because results are float32):
  - `test_weights_sum_to_one`: for skew in {0.0, 1.0, 2.0}, the 16 weights sum to 1.0.
  - `test_uniform_at_zero_skew`: every entry == 0.0625 (1/16).
  - `test_bucket_zero_grows_with_skew`: w[0] at skew 0.0 == 0.0625; at skew 1.0 ≈ 0.295794 (1 / H₁₆, H₁₆ ≈ 3.380729); at skew 2.0 ≈ 0.631175 (1 / Σ₁¹⁶ k⁻² ≈ 1/1.584346). Assert the hand values AND strictly increasing order.
  - `test_bucket_zero_hottest`: at skew 1.0, `w[0] > w[1]` and weights are non-increasing across i.
- `factory test tests/sim/test_key_buckets.gd` must pass, then the full gate.

## Constraints
- Expected size: ~15 lines `sim/key_buckets.gd` + ~35 lines the test. Much bigger -> stop and report.
- `sim/` is pure: `RefCounted` only, no Node/SceneTree/`res://game`. Static types everywhere.
- Commit the Godot-generated `.uid` files for both new scripts.

## Out of scope
- Assigning requests to buckets or sampling traffic into them — later sim work uses these weights.
- Per-endpoint or per-level skew storage — levels stay Dictionaries today; no schema change here.
- Any dependency on `Flow` (T1) — keep this file standalone.
