Status: done
Gate: PASS (lint, test)
## Changed
- `game/main.gd`: added `var save_path: String` (default `""` when `DisplayServer.get_name() == "headless"`, else `"user://design_%s.json" % LEVEL_PATH.get_file().get_basename()`; settable before tree entry). `_ready` now reads the save via `DesignStore.read` when a path is set and, if it yields a non-empty `Design`, restores it with `_build.show_design(saved)` (and seeds `_last_saved` so restoring never rewrites the file); otherwise adds the client as before. Added `_save_design()`: no-op when `save_path` is empty or `state != "build"`, encodes the design and writes only when the text differs from `_last_saved`. Called from a repeating 0.5 s Timer created in `_ready` (mirrors the `_status_timer` pattern) and at the top of a successful `_on_launch_pressed`. No new signals.
- `tests/game/test_autosave.gd`: new test file (+ generated `.uid`).
- `docs/05-mvp-scope.md`: UI row now includes "autosave of the current design".
- `docs/04-tech-stack.md`: Save / progress row now says the design is autosaved per level and runs in progress are not saved.

## Tests
- `test_design_comes_back_after_a_reload` in `tests/game/test_autosave.gd`: real palette clicks, port-to-port drags, a CountRow/Plus click and a title-bar drag; after a 0.75 s wait the save file exists and equals the reloaded design (compared through JSON on both sides), app shows count "2", Launch is enabled.
- `test_bad_or_empty_save_opens_the_starting_canvas`: corrupt text and a valid `{"nodes": {}}` save both open the canvas with only `client_1` and no edges, no script errors.
- `test_saving_is_off_by_default_in_tests`: an unset Main has `save_path == ""` and writes no file (AC3).
- `factory test tests/game/test_autosave.gd` PASS, `factory test tests/game/test_main_flow.gd` PASS, `factory gate --item 97 --task 3` PASS (lint, test).

## Follow-ups
- The packet's suggested assertion `parse_json(file).dict() == design.to_dict()` does not work in this Godot version: the JSON parser returns floats for every number (and `.dict()` is not available on a Dictionary-typed Variant), so the file and `to_dict()` differ on int-vs-float alone. The test compares both sides through `JSON.parse_string(...)` instead, which proves the same thing.
- Retry empties the canvas and the autosave then persists the empty design; the packet scoped run-state/Retry out, so no special handling was added.
