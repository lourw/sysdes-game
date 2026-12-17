Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/component_node.gd`: app nodes now show a `- N +` row (`CountRow` with `Minus`, `Count`, `Plus`); added `count_changed(id, count)` signal, `set_count()`, and `MIN_COUNT`/`MAX_COUNT` (1..20) clamping in `_on_step`.
- `game/build/build_view.gd`: `add_component` connects the node's `count_changed` to `_on_count_changed`, which writes the new count to `design.nodes[id]["count"]`.
- `tests/game/test_build_view.gd`: added the packet test.
## Tests
- `test_instance_count_updates_design_and_stops_at_one` in `tests/game/test_build_view.gd`: proves plus/minus update the design's count, the count never drops below 1 (node label reads "1"), and never exceeds 20. Wrote the test first and saw it fail before implementing.
## Follow-ups
- The node clamps at 1/20 and skips emitting when the value wouldn't change; the packet didn't dictate whether an out-of-range press should show a status message.
- Only app nodes get the row; if other countable types arrive later, gate on a per-type table instead of `type == "app"`.
