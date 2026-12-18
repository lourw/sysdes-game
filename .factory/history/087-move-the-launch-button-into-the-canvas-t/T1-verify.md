Verdict: PASS

## AC check
- AC1: ✅ test_launch_sits_in_the_canvas_toolbar asserts m._launch is kids.back()
  of get_menu_hbox() and kids[-2] is VSeparator; removing the reparent breaks it.
  ("stands out" styling itself untested — see nit.)
- AC2: ✅ disabled-until-path: test_launch_needs_a_complete_path (helper now
  returns m._launch). Real click starts run: PlayerInput.click_control →
  state=="run" in the new test, plus test_run_input.gd. Hidden during run:
  assert_false(is_visible_in_tree()). Back after Retry: behavior intact via
  _set_state/_launch.visible=next=="build" (main.gd:124), but see nit.
- AC3: ✅ new test asserts tooltip_text == "Connect a client to a db to launch"
  while disabled and "" once _wire_client_to_db enables it; dropping the
  tooltip block (main.gd:116-119) fails both asserts.

## Findings (FAIL only if at least one is blocking)
- [nit] game/main.gd:40-41: the "stands out" styling (custom_minimum_size.x=80,
  font_color override) has no test. Scenario: someone deletes both lines and
  Launch becomes an anonymous icon-sized button; AC1's third clause breaks and
  the suite stays green. A one-line assert on custom_minimum_size.x would close it.
- [nit] tests/game/test_main_flow.gd:161: after Retry the test asserts Launch is
  disabled but never that it is visible again (AC2 "back after Retry"). It works
  structurally (Launch is now inside BuildView and _set_state re-shows it), but
  no test would catch a regression that leaves _launch.visible=false after
  _on_retry_pressed. Consider assert_true(_launch(m).is_visible_in_tree()) there.

## Tests run
- factory test tests/game/test_main_flow.gd: PASS (fresh)
- factory test tests/game/test_autosave.gd: PASS (fresh)
- factory test tests/game/test_run_input.gd: PASS (fresh)
- factory gate --item 87 --task 1: PASS (lint, test)

## Notes
- No stale $Launch / get_node("Launch") lookups remain (rg: only main.gd:34).
- Diff scope: 3 files, ~48 lines, matches the ~50 estimate; touched files
  avoid the forbidden sim/, addons/, game/run/, game/build/ paths.
- _hide_gut_panel mirrors the existing test_run_input.gd pattern; new test
  performs a real click via player_input.gd per the constraint.
