Verdict: PASS

## AC check
- AC2: ✅ `test_space_drag_moves_the_canvas_without_a_click_first` (tests/game/test_build_view.gd:237).
  Phase 1: fresh view + 3 frames awaited, Space down, left press at empty canvas (450,350), 5 motions
  with `relative` + LEFT mask, release, Space up — asserts `scroll_offset` changed (proves the
  `_ready` deferred `grab_focus`; without it, key events never reach GraphEdit).
  Phase 2: `PlayerInput.click_control` on the `db` button — guarded by `design.nodes.size()==1` so the
  click provably landed and moved focus to the button — then a second Space+drag asserts `scroll_offset`
  changed again (proves the `_on_palette_pressed` `grab_focus`). Removing either fix breaks its assertion;
  no signal emission or handler calls; all input is real events.
  Ran `factory test tests/game/test_build_view.gd`: 10/10 pass, 52 asserts.
  `factory gate --item 85 --task 2`: PASS (lint + test).

## Findings (FAIL only if at least one is blocking)
- [nit] `tests/game/test_build_view.gd:187`: the comment says GraphEdit reads held Space "from the
  Input singleton", which contradicts the focus-gating premise (singleton state is focus-independent;
  the packet and the sibling comment say focus is required). Harmless — `Input.parse_input_event`
  covers both mechanisms and the packet's literal "keycode on mouse events" is impossible in Godot 4
  (InputEventMouse has no keycode) — but the wording could mislead a maintainer into thinking the
  grab_focus calls are droppable. Scenario: future reader deletes a grab_focus trusting the comment.
- [nit] `git show --stat 00a7fdf`: 78 insertions vs the packet's ~50 expected; the overage is the
  inline `_space_drag` helper and comments, still 2 files. Within tolerance, noted for the record.
- Note (not a finding): as a read-only verifier I could not re-run the red-without-fix check or the
  Godot 4.7 source; the builder's report claims red-first, the test's guards rule out the vacuous
  paths (click landed, before-snapshot taken after layout settles), and the asserted behavior maps
  exactly onto the two changed lines.

Scope: touches only game/build/build_view.gd (deferred grab at end of `_ready` after
`add_child(_status_timer)`, line 71; grab after `add_component` in `_on_palette_pressed`, line 133)
and the test file. `sim/`, `addons/`, player_input.gd, palette focus_mode untouched. No debug code.
