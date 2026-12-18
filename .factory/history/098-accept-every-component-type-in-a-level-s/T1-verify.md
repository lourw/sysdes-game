Verdict: PASS

## AC check
- AC1: ✅ `test_every_registered_component_is_valid` (tests/sim/test_level_validator.gd:38) sets the palette to the nine types written out literally and asserts no errors; it would fail against the old `COMPONENTS` list (replica/cache/cdn/queue/worker would each raise "unknown component"). `test_unknown_component` (test_level_validator.gd:27) still asserts exactly one error naming "palette" and "quantum", proving unregistered types are rejected by name. Neither test derives expectations from the registry, so neither is tautological.

## Findings (FAIL only if at least one is blocking)
- None blocking. Verified: `COMPONENTS` removed; palette check requires `entry is String` and `ComponentRegistry.TYPES.has(entry)` (sim/level_validator.gd:44-47), so non-String entries are still reported; registry has exactly the nine types (sim/components/registry.gd:6-16); diff is confined to the 2 files (~20 lines), `registry.gd` and other validator checks untouched; header comment corrected. `factory test tests/sim/test_level_validator.gd` PASS; `factory gate --item 98 --task 1` PASS (lint + test).
