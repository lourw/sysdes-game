Verdict: PASS

## AC check
- AC3: ✅ `test_sql_single_primary_documented` (tests/test_docs.gd:10) asserts the exact strings added to the docs: "Only one DB Primary can be wired" (docs/03-simulation-model.md:101), "never applies to primaries" (:116), "**SQL** database" + "all writes" in the DB Primary row (:221), and "NoSQL" in the out-of-scope list (docs/05-mvp-scope.md:26). Sharding-as-later is already stated (docs/05:26 out-of-scope list; docs/03:389 "later chapters"). The test reads the real files, so it fails if any of these statements is removed — not tautological. Focused `factory test tests/test_docs.gd` PASS; full `factory gate --item 91 --task 2` PASS (lint + test).

## Findings
- [nit] tests/test_docs.gd:10: the test pins the new "NoSQL" mention but not "sharding" in the out-of-scope list, so a later edit could drop sharding while AC3's test still passes. Packet said sharding was already there, so no new assertion was mandated; adding `assert_string_contains(scope, "sharding")` would close the gap.

Scope check: commit touches exactly docs/03 (8 lines), docs/05 (1 line), and the doc test — within the ~10-line budget once the required test is counted. Read Replica row appears only as diff context (unchanged). docs/07-aws-calibration.md untouched. No leftover debug code.
