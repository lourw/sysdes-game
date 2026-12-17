Status: done
Gate: PASS (lint, test)
## Changed
- `sim/flow.gd`: new `Flow` value type (`RefCounted`, `const K = 16`, `rates: Dictionary` class -> PackedFloat32Array) with `sum`, `scale`, `add`, `split`, `filter_classes`, `filter_bucket`; all O(classes × K), non-mutating ops duplicate.
- `sim/flow.gd.uid`, `tests/sim/test_flow.gd.uid`: Godot-generated, left for the scheduler's commit.
- `tests/sim/test_flow.gd`: GUT tests with hand-computed float32-exact numbers.
## Tests
- `test_scale_conserves` in `tests/sim/test_flow.gd`: sum() == 300 over both classes; scale(0.25) gives 75.
- `test_add_conserves` in `tests/sim/test_flow.gd`: a.add(b) -> exact 370 == 300 + 70; b-only class "write" inserted; shared "api" merged bucket-wise to [110, 60, 25, 25].
- `test_split_conserves` in `tests/sim/test_flow.gd`: split([0.5, 0.3, 0.2]) -> 3 flows summing back to 300 (±1e-2); self unchanged.
- `test_filter_conserves` in `tests/sim/test_flow.gd`: filter_classes(["api"])+(["read"]) == sum() == 300; filter_bucket(0) == 160 (100+60); self unchanged after both.
## Follow-ups
- Packet said "PackedFloat32Array assignment copies values — rely on that instead of writing a copy helper", but values pulled out of a Dictionary alias the stored array in this Godot build (split/filter corrupted self until `.duplicate()` was added). Kept plain assignment only for same-dictionary write-back (`scale`, `add`) and `duplicate()` at every Dictionary boundary; documented in the flow.gd header. Worth correcting the doc/snippet guidance if it is reused.
- No assert that `add` leaves `other` unaliased from the inserted array; `duplicate()` covers it but it is untested (kept to packet's listed asserts).
