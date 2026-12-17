Status: done
Gate: PASS (lint, test)
## Changed
- `sim/design.gd`: in `add_edge`, after the duplicate check and before appending, refuse a wire into a `db` when an existing edge already points at a different `db` node — returns "Only one primary database can take writes".
- `tests/sim/test_design.gd`: added regression test `test_second_primary_is_refused`.

## Tests
- `test_second_primary_is_refused` in `tests/sim/test_design.gd`: proves app -> db is accepted, app2 -> db (shared primary) is accepted, app -> db2 and app2 -> db2 are both refused with the exact message and don't change the edge count, app -> db2 is accepted after `remove_node("db")`, and a new db3 is wireable after `remove_edge("app", "db2")`. Confirmed red before the fix (4 assertion failures), green after.
- Full gate (`factory gate --item 91 --task 1`): lint + all tests pass.

## Follow-ups
- `Design.from_dict` does not validate the single-primary rule, so a hand-edited JSON with two primaries would still load; the packet did not ask for load-time validation.
- Docs already describe a single DB Primary for writes (docs/03, docs/05), so no doc change was needed.
