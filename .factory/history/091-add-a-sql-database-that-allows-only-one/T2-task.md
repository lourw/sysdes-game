## Goal
Record the owner's decision: the database is SQL with a single write primary. Scaling writes horizontally comes later.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:95-118`: wiring and routing rules; rule 6 splits evenly across nodes of the same type
- `docs/03-simulation-model.md:215-223`: component table, rows DB Primary and Read Replica
- `docs/05-mvp-scope.md:10-27`: in scope and out of scope

## Do
- In the wiring rules, next to the rule that rejects cycles, say that only one DB Primary can be wired.
- In routing rule 6, say it never applies to primaries.
- In the DB Primary row, say it is a SQL database and takes all writes, so write capacity grows only with a bigger size. Leave the Read Replica row as it is.
- In `docs/05-mvp-scope.md`, add NoSQL databases to the out of scope list. Sharding is already there.

## Verify
- `factory test tests/test_docs.gd` must pass, then the full gate

## Constraints
- Expected size: ~10 changed lines across 2 files. If it's much bigger, stop and report.
- Docs only. Leave the pricing table in `docs/07-aws-calibration.md` alone.
