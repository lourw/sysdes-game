Verdict: PASS

## AC check
- AC1: ✅ `test_bad_event`, `test_bad_patch`, `test_bad_endpoint_work` (tests/sim/test_level_validator.gd:79,117,137) each run one good + one broken entry per rule, assert exactly 1 error and that it names the indexed field (`events[1]`, `patches[1]`, `endpoints[1].work`); every message goes through `_err(path, ...)` (sim/level_validator.gd:279) which prefixes the file name (asserted by test_missing_field_names_file_and_field). Rules match the sim's actual skip semantics: events.gd:19-34, simulator.gd:44-52 (missing penalty defaults to 0 and is kept — correctly not an error), endpoints.gd:12-45 (WORK_OPS matches `_class_for_op`). `test_good_events_validate_clean` pins boundary-valid cases (factor 0.0, at 0). `factory gate --item 110 --task 1` PASS (lint + test); test_levels_valid.gd green; data/ untouched.

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/level_validator.gd:151`: a non-integer duration in (0,1), e.g. `{"kind":"crash","node":"api","at":1,"duration":0.5}`, passes the validator (float > 0) but `Events._init` does `int(entry.get("duration", 0))` (sim/events.gd:24) → truncated to 0 → the event is silently skipped, the one residual gap to the "anything the sim skips is an error" goal. Scenario: level with duration 0.5 loads clean, event never fires. Fix: also reject non-integral `at`/`duration` (mirror `_check_length`'s floorf check).
- [nit] `sim/level_validator.gd:204`: validator hard-couples to private `Endpoints._class_for_op` while `WORK_OPS` (:15) duplicates its match list; adding an op to endpoints.gd keeps validation correct but makes the "expected read or write..." message stale. Fix: derive the message list from one source.

No blocking issues: no scope creep (only the two files, no data/), no leftover debug code, tests are falsifiable (removing any check breaks the count==1 assertion).
