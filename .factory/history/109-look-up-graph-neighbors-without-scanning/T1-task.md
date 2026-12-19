## Goal
Neighbor lookups cost one dictionary read.
## Read first (only these)
- `sim/design.gd`: whole file; `version` marks graph changes
- `game/build/build_view.gd` (`reset_canvas`): clears `nodes` and `edges` directly, without a version change
- `tests/sim/test_design.gd`: style
## Do
- Build both neighbor maps in one pass over `edges`, keeping edge order and no duplicates, when the cached version differs from `version`. `downstream` and `upstream` return the cached typed arrays, empty for an unknown id. Comment that callers must not modify them.
- Every edit must bump `version`: `from_dict` appends edges directly, and `add_edge` calls `topo_order()` before it bumps. `topo_order()` must not read a stale cache.
- Add `Design.clear()`, which empties both and bumps `version`, and use it in `reset_canvas`.
## Verify
- In `tests/sim/test_design.gd`: `test_neighbors_follow_every_edit` (check both directions after add_edge, remove_edge, remove_node, clear and from_dict), and `test_refused_cycle_leaves_neighbors_alone`.
- The full gate must pass; no simulation number may change.
## Constraints
- Expected size: ~45 changed lines plus tests.
