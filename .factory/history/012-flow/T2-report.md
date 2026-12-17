Status: done
Gate: PASS (lint, test)
## Changed
- `sim/key_buckets.gd`: new `KeyBuckets` (`RefCounted`, `const K: int = 16`) with a single `static func weights(skew: float) -> PackedFloat32Array`: `w[i] = (i+1)^(-skew)` normalized to sum 1. No special case for skew 0 (the formula yields exactly 1/16); bucket 0 hottest by construction.
- `sim/key_buckets.gd.uid`, `tests/sim/test_key_buckets.gd.uid`: Godot-generated, left untracked for the scheduler's commit.
- `tests/sim/test_key_buckets.gd`: GUT tests per packet, `assert_almost_eq` tolerance 1e-5.
## Tests
- `test_weights_sum_to_one` in `tests/sim/test_key_buckets.gd`: 16 weights sum to 1.0 at skew {0, 1, 2}.
- `test_uniform_at_zero_skew` in `tests/sim/test_key_buckets.gd`: every entry == 1/16 at skew 0.
- `test_bucket_zero_grows_with_skew` in `tests/sim/test_key_buckets.gd`: hand-computed w[0] values 0.0625 / 0.295794 (1/H16) / 0.631175 (1/1.584346) and strictly increasing with skew.
- `test_bucket_zero_hottest` in `tests/sim/test_key_buckets.gd`: at skew 1, w[0] > w[1] and weights non-increasing across i.
## Follow-ups
- None. T1's note about Dictionary-aliased PackedFloat32Array does not apply here (no Dictionary involved).
