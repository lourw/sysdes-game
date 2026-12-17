Verdict: PASS

## AC check
- AC2: ✅ `tests/sim/test_key_buckets.gd` proves all three properties, and the hand values check out against an independent recomputation:
  - Sums to 1 at skew {0,1,2}: `test_weights_sum_to_one` (tolerance 1e-5; float32 error ~1e-6, safe margin).
  - Uniform at skew 0: `test_uniform_at_zero_skew` asserts 0.0625/bucket (exact in float32; pow(k, -0.0)=1.0, total=16.0 exactly).
  - Bucket 0 grows with skew: `test_bucket_zero_grows_with_skew` asserts w[0] = 0.0625 / 0.295794 / 0.631175 at skew 0/1/2 plus strict increase. Independently verified: 1/H16 = 0.29579419, 1/Σ k⁻² (1..16) = 0.63117505. `test_bucket_zero_hottest` adds non-increasing order at skew 1.
  - Non-tautological: constants are external hand values; dropping normalization, flipping the exponent sign, or changing K each trips at least one assert.

## Evidence
- `factory test tests/sim/test_key_buckets.gd` → PASS (fresh 4s run).
- `factory gate --item 12 --task 2` → PASS (lint, test).
- Negative control: `factory test` on a nonexistent file FAILS with "no such test file", confirming the runner actually executes the named file rather than passing vacuously.
- Worktree clean at 86607f43b478; diff contains exactly the 4 expected files (impl + test + both `.uid`).

## Constraints
- sim/ pure: `RefCounted`, static func, no Node/SceneTree/Flow dependency. ✅
- Size in budget (20 + 36 lines vs ~15 + ~35). ✅
- `.uid` files committed. ✅
- Docs comment matches `docs/03-simulation-model.md` §"Key buckets" (K=16, bucket 0 hottest, skew 0 uniform). ✅

## Findings
- [nit] `tests/sim/test_key_buckets.gd:5`: loop var `skew` in `[0.0, 1.0, 2.0]` is an untyped Variant; explicit typing would match the repo's static-typing style, though lint passes and tests run correctly.

No blocking issues.
