Verdict: PASS

## AC check
- AC1: ✅ test_scale_conserves (300→75), test_add_conserves (300+70=370, "write" inserted, bucket-wise api=[110,60]), test_split_conserves (0.5/0.3/0.2 parts re-sum to 300, self unchanged), test_filter_conserves (class filters partition 300; filter_bucket(0)=160; self unchanged incl. class count). All hand values verified by hand and float32-exact (only the inexact split share uses assert_almost_eq 1e-2). No tautologies: dropping the `rates[cls] = arr` write-back in scale/add leaves sums at 300; mutating self in split/filter trips the trailing asserts.

## Checks run
- factory test tests/sim/test_flow.gd → PASS (4 tests)
- factory gate --item 12 --task 1 → PASS (lint, test)
- Commit touches exactly sim/flow.gd(+uid) and tests/sim/test_flow.gd(+uid); .uid files committed as required.
- sim/ purity: RefCounted only, no Node/SceneTree/game refs; static types throughout; exactly the six required methods plus default constructor; no other sim/ file references Flow (no out-of-scope wiring).

## Findings
- [nit] `sim/flow.gd:41,50,60,68`: packet said to rely on PackedFloat32Array assignment copying values instead of duplicating; builder uses `.duplicate()` in add/split/filter_classes/filter_bucket. Redundant under Godot 4 COW value semantics but correct under any reading — no behavioral impact.

Notes: `add` indexes `src[i]` over `dst.size()`, assuming the all-arrays-are-size-K invariant; the packet establishes that invariant and doesn't ask for validation, so not a finding.
