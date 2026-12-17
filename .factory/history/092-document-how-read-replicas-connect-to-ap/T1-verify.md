Verdict: PASS

## AC check
- AC1: ✅ `docs/03-simulation-model.md:223` (Read Replica row): "Apps must be wired to each replica they read from; with no app wired to it, a replica serves nothing but still costs money." The writes-to-primary half is stated at `03:101` ("Only one DB Primary can be wired: it is the single write primary") and `03:222` ("takes **all writes**"), and explicitly at `02-core-loop.md:200` ("the App connects to the primary for writes and to each replica for reads"). Covered by `test_replica_wiring_is_documented`.
- AC2: ✅ `docs/03-simulation-model.md:102`: replication is "automatic", "isn't an edge... carries no requests and can't be wired by hand", "The canvas shows it as a dashed line". All four elements present; test asserts "dashed line".

Test non-tautology checked: pre-commit (`3f9943c^`) 03 contained no "dashed" anywhere and the old Read Replica row had no "wired" — reverting the docs breaks the test. Row lookup guards against a vacuous pass with `assert_gt(row.length(), 0)`. Style matches `test_sql_single_primary_documented`; static typing used.

`factory test tests/test_docs.gd`: PASS. `factory gate --item 92 --task 1`: PASS (lint, test).
Scope: 14 insertions / 1 deletion across the 3 packet-named files; `sim/`, `game/`, `addons/` untouched; no leftover debug code.

## Findings
- [nit] `tests/test_docs.gd:28`: `assert_string_contains(sim, "dashed line")` is not anchored to the §3 replication bullet — an unrelated future use of "dashed line" could mask deletion of the AC2 bullet. Matches the packet's Verify spec verbatim, so not a violation.
- [nit] `docs/03-simulation-model.md:223`: the replica row states read-wiring and idle cost, but "wired to the primary for writes" only appears in 03 indirectly (lines 101/222) and explicitly in 02-core-loop. A one-clause addition ("writes always go to the primary") would make the row self-contained for later tickets.
