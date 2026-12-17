## Goal
Only one `db` in a design may have incoming wires, so writes always have a single primary.

## Read first (only these; use the line ranges)
- `sim/design.gd:11-44`: `add_node`, `remove_node`, `add_edge`, `remove_edge`
- `tests/sim/test_design.gd:1-31`: helper `_linear()` (client -> lb -> app) and test style

## Do
- First add the regression test below and see it fail.
- In `add_edge`, after the duplicate check and before the edge is appended: if the target's type is "db" and an existing edge points at a different node of type "db", return "Only one primary database can take writes".
- The editor already shows `add_edge`'s reason in its status label, so `game/` needs no change.

## Verify
- Add test `test_second_primary_is_refused` in `tests/sim/test_design.gd`. Start from `_linear()` and add `app2`, `db` and `db2`; wire lb -> app2.
  - app -> db is accepted, and app2 -> db is accepted (a shared primary).
  - app -> db2 and app2 -> db2 both return the message, and the edge count doesn't change.
  - After `remove_node("db")`, app -> db2 is accepted.
  - After `remove_edge("app", "db2")`, a newly added `db3` can be wired from app.
- `factory test tests/sim/test_design.gd` must pass, then the full gate

## Constraints
- Expected size: ~40 changed lines across 2 files. If it's much bigger, stop and report.
- `sim/` stays pure: no Node classes. Use static types.
- Don't touch: `game/`, `addons/`, `sim/simulator.gd`
