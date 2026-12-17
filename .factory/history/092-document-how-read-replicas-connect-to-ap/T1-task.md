## Goal
Write down how replicas connect, so later tickets build the same thing.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:98-118`: §3 The graph — wiring bullets and routing rules (note: line 101 now states only one DB Primary can be wired, and rule 6 now says even-split never applies to primaries; the new replica wiring bullet must not contradict this)
- `docs/03-simulation-model.md:215-223`: component table, row Read Replica (line 222; line 221, DB Primary, was reworded to "single SQL primary" — context only, don't edit)
- `docs/02-core-loop.md:184-198`: the wiring diagram and the notes under it

## Do
- In the Read Replica row (`docs/03-simulation-model.md:222`), add: apps must be wired to each replica; with no app wired to it, a replica serves nothing but still costs money.
- In the wiring rules (the §3 bullets at `docs/03-simulation-model.md:100-102`, next to the existing single-primary bullet on line 101), add: replication from the one primary to every replica is automatic. It isn't an edge in the design, so it carries no requests and can't be wired by hand. The canvas shows it as a dashed line.
- In the `02-core-loop.md` notes (the bullet list under the diagram, lines 196-203), add one bullet: the App connects to the primary for writes and to each replica for reads.

## Verify
- Add test `test_replica_wiring_is_documented` in `tests/test_docs.gd`, in the style of `test_claude_md_covers_rules` (and the existing `test_sql_single_primary_documented`): the Read Replica row of `docs/03-simulation-model.md` contains "wired", and the file contains "dashed line". Note the Read Replica row (line 222) contains neither word yet — both come from the edits above.
- `factory test tests/test_docs.gd` must pass, then the full gate

## Constraints
- Expected size: ~25 changed lines across 3 files. If it's much bigger, stop and report.
- Don't touch: `sim/`, `game/`, `addons/`
