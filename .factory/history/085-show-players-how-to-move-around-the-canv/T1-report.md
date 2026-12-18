Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/build_view.gd`: added `CONTROLS_HELP` constant with the six control lines; in `_ready`, after the palette-button loop, added a `Label` named `Help` to the palette with `AUTOWRAP_WORD_SMART`, font size 12 and dimmed `modulate`. Also set `custom_minimum_size = Vector2(140, 0)` on the label (see follow-ups: required, not cosmetic).
- `tests/game/test_build_view.gd`: added `test_controls_help_is_visible`.
## Tests
- `test_controls_help_is_visible` in `tests/game/test_build_view.gd`: proves `Layout/Palette/Help` exists, is in the tree and visible, its text mentions Move canvas, Zoom, Move component, Connect, Disconnect and Delete, and the palette is still 140 px wide after 2 frames.
- Full suite via `factory gate --item 85 --task 1`: PASS (lint + test). The pre-existing real-mouse drag tests (`test_dragging_between_ports_draws_a_wire`, `test_moving_a_component_updates_the_design`) pass again after the min-width fix.
## Follow-ups
- Deviation from the packet (one line, necessary): without `custom_minimum_size` on the Help label, the two real-mouse drag tests broke deterministically. Root cause: an autowrap Label measured at width 0 reports a ~3877 px min height (palette combined min went 140x~150 → 140x3877); the container re-layout storm makes GraphEdit's 4.x scroll-stability compensation latch `scroll_offset = (0, -720)`, which pushes every new node below the viewport, so the drag presses land outside the window. Pinning the label's min width to the palette's 140 px keeps its min height sane (palette min becomes 140x477) and the scroll offset stays (0, 0). Worth knowing if any other autowrap Labels are added near the GraphEdit.
- No new `class_name` was added, so no re-import or `.uid` file is needed.
