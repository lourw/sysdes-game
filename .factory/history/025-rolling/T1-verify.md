Verdict: PASS

## AC check
- AC3: ✅ `test_apply_to_model` (tests/sim/test_release.gd:13) applies `Release.new("v2.1", 0.3)` to `NodeModel.new(2, 7.0)` and asserts `m.mu == 10.0` plus `m.step(10.0)["rho"] == 0.5`. Hand-computed constants, not tautological: an inverted multiplier (mu × 0.7) or a no-op `apply_to` fails both asserts. `test_mu_multiplier` pins the multiplier, `test_from_dict` covers defaults (empty dict → mu unchanged) and round-trip. Focused test PASS; full gate (lint + test) PASS.

## Findings
- [nit] `tests/sim/test_release.gd:10`: `assert_almost_eq(r.mu_multiplier(), 1.0 / 0.7, ...)` re-derives the implementation's exact expression, so it alone would pass under a mirrored bug — but it mirrors the packet spec verbatim and the real numeric pinning happens in `test_apply_to_model`, so no action needed.

Scope: diff touches only `sim/release.gd`, its `.uid`, the test, and its `.uid` (32 + 31 lines, within the ~30/~35 budget). No edits to simulator/operations/snapshot (out-of-scope list respected). `sim/` purity holds: `Release extends RefCounted`, no Node, no global rand. Both generated `.uid` files committed as required. No leftover debug code.
