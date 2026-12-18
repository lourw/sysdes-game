## Goal
Write a Design to a JSON file and read it back, returning null for anything unusable.

## Read first (only these)
- `sim/design.gd` (`to_dict`, `from_dict`, `add_edge`): the format; `from_dict` trusts its input, so the store must validate first
- `tests/sim/test_design.gd`: test style

## Do
- Add `game/design_store.gd`: `class_name DesignStore`, `extends RefCounted`, static functions only.
- `static func encode(design: Design) -> String`: `JSON.stringify(design.to_dict(), "", false)`. The `false` keeps key order: node order breaks ties in `topo_order`, so sorting the keys could change a run.
- `static func write(path: String, text: String) -> bool`: open with `FileAccess.WRITE`, store the text, close. If it can't open, `push_warning` and return false.
- `static func read(path: String) -> Design`: return null when the file is missing or the content is invalid. Parse with a `JSON` instance and `parse()`, because `JSON.parse_string` logs an error on bad text.
- Valid means: the root is a Dictionary, `version` equals 1, `nodes` is a Dictionary, and `edges` is an Array. Every node is a Dictionary with a String `type`, a numeric `count` and a `position` Array of 2 numbers. Every edge is an Array of 2 Strings.
- Build the result with `Design.from_dict` from the nodes and an empty edge list, then add each edge with `add_edge`. Return null if any edge is refused.

## Verify
In new `tests/game/test_design_store.gd`, using `user://test_design_store.json` and deleting it in `after_each`:
- `test_design_survives_a_round_trip`: a design with `lb_1` added before `app_1` (count 3, position [310.5, -40.0]) and one edge comes back with equal ids in the same order, count, position and edges.
- `test_unusable_files_read_as_null`: a missing file, `"{oops"`, `"[]"`, version 2, a node without a type, and an edge to an unknown node all return null.
- `factory test tests/game/test_design_store.gd` must pass, then the full gate

## Constraints
- Expected size: ~80 changed lines across 2 files plus `.uid` files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/main.gd`, `game/build/`
