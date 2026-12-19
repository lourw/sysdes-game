Status: done
Gate: PASS (lint, test)
## Changed
- `sim/design.gd`: `downstream`/`upstream` now read cached `_down`/`_up` maps (one dict read) rebuilt in a single pass over `edges` only when `version` changed; edge order kept, no duplicates; comment warns callers not to modify the shared arrays. Added `clear()` (empties nodes + edges, bumps `version`). `from_dict` bumps `version` after its direct edge appends. `topo_order` still scans `edges` directly, with a comment that it must not read the mid-edit-stale cache (`add_edge` cycle-checks before bumping).
- `game/build/build_view.gd`: `reset_canvas` calls `design.clear()` instead of clearing `nodes`/`edges` directly, so the version bump invalidates the caches.
## Tests
- `test_neighbors_follow_every_edit` in `tests/sim/test_design.gd`: both directions stay correct after add_edge, remove_edge, remove_node, clear and from_dict, and unknown ids read empty.
- `test_refused_cycle_leaves_neighbors_alone` in `tests/sim/test_design.gd`: a refused cycle leaves both neighbor maps untouched and leaks no edge.
## Follow-ups
- None. `test_duplicate_is_independent` appends to `copy.edges` directly without a version bump; that is a test exercising raw fields, and no neighbor read follows, so it was left as is.
