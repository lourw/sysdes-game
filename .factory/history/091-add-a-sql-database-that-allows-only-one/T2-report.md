Status: done
Gate: PASS (lint, test)
## Changed
- `docs/03-simulation-model.md`: wiring rules now say only one DB Primary can be wired (next to the cycle rejection); routing rule 6 says the even split never applies to primaries; DB Primary row says it is a **SQL** database that takes **all writes**, so write capacity grows only with a bigger size. Read Replica row untouched.
- `docs/05-mvp-scope.md`: added "NoSQL databases" to the Out of scope (later) list (sharding was already there).
- `tests/test_docs.gd`: added `test_sql_single_primary_documented` pinning the AC3 strings in the two docs.
## Tests
- `test_sql_single_primary_documented` in `tests/test_docs.gd`: proves docs state the single-writable-primary wiring rule, that rule 6 excludes primaries, that the DB Primary is SQL and takes all writes, and that NoSQL is out of scope. Failed before the doc change (4/9 asserts), passes after.
- `factory gate --item 91 --task 2`: PASS (lint, test).
## Follow-ups
- `Design.from_dict` still does not validate the single-primary rule at load time (carried from T1; out of this packet's scope).
- Pricing table in `docs/07-aws-calibration.md` left alone as instructed; it already says RDS (PostgreSQL/MySQL), which is consistent.
