Status: done
Gate: PASS (lint, test)
## Changed
- `docs/03-simulation-model.md`: added §3 wiring bullet — replication from the one primary to every replica is automatic, isn't an edge, carries no requests, can't be wired by hand, shown as a dashed line on the canvas. Consistent with the single-primary bullet above it and rule 6.
- `docs/03-simulation-model.md`: Read Replica table row now says apps must be wired to each replica they read from, and a replica with no app wired to it serves nothing but still costs money.
- `docs/02-core-loop.md`: added a bullet under the wiring diagram notes — the App connects to the primary for writes and to each replica for reads; replication is automatic (dashed line), never a wire.
- `tests/test_docs.gd`: added `test_replica_wiring_is_documented`.
## Tests
- `test_replica_wiring_is_documented` in `tests/test_docs.gd`: proves the Read Replica row contains "wired" and the file contains "dashed line". Written first; failed on both asserts before the doc edits, passes after.
- `factory test tests/test_docs.gd`: PASS. `factory gate --item 92 --task 1`: PASS (lint, test).
## Follow-ups
- None. Kept the 02-core-loop bullet to the packet's wording plus the dashed-line note; no sim/game changes (docs-only task).
