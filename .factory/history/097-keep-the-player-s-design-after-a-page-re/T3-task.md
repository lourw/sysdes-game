## Goal
Save the design shortly after any edit and restore it when the game loads.

## Read first (only these)
- `game/main.gd`: the whole file (104 lines; `LEVEL_PATH` L7, `_ready` L23-39, `_on_launch_pressed` L47-52)
- `game/design_store.gd`: the whole file (83 lines; `encode` L11, `write` L16, `read` L26 returns null for missing/corrupt/unusable saves)
- `game/build/build_view.gd` (`show_design` L104-110)
- `tests/game/test_main_flow.gd` (`_main` L7, `_graph` L14, `_launch` L18, `_wire_client_to_db` L31; `_main` does not set `save_path`, so the new test instantiates Main itself)
- `tests/game/test_build_view.gd` (drag patterns from cf3e1b1: port-to-port drag L48-69, drag-by-title L99-117)
- `tests/helpers/player_input.gd`: real input in tests (`click`, `click_control`, `drag`, `press_key`)
- `docs/05-mvp-scope.md` (the "In scope" table, UI row L19)
- `docs/04-tech-stack.md` (the "Save / progress" row, L119)

## Do
- Add `var save_path: String` to `Main`, where an empty string turns saving off. Its default is empty when `DisplayServer.get_name() == "headless"`, so tests never touch a player's save. Otherwise it is `"user://design_%s.json" % LEVEL_PATH.get_file().get_basename()`. It must be settable before the node enters the tree (`_ready` reads it; the scene cannot set it).
- In `_ready`, replace the unconditional `_build.add_component("client")` (L37): if `save_path` is not empty, `var saved: Design = DesignStore.read(save_path)`. If `saved` is non-null and `saved.nodes` is not empty, call `_build.show_design(saved)`. Otherwise add the client as now.
- Add `_save_design()`: do nothing if `save_path` is empty. `var text: String = DesignStore.encode(_build.design)`; write it with `DesignStore.write(save_path, text)` only if the text differs from the last text written (keep that in a `String` member, so restoring a save does not rewrite it).
- Call `_save_design()` from a repeating 0.5 s Timer created in `_ready` (mirror the `_status_timer` pattern in `build_view.gd` L63-67) while `state == "build"`, and at the top of a successful launch (in `_on_launch_pressed`, right after the `_launch.disabled` guard). Comparing the text catches every kind of edit, including moves and counts, which don't emit `design_changed` (moves only update `design.nodes[id]["position"]` via `_on_node_moved`). Don't add new signals.
- Docs: in the "UI" row of the 05 "In scope" table (L19) add "autosave of the current design". In the 04 "Save / progress" row (L119) say the design is autosaved per level and that runs in progress are not saved.

## Verify
In new `tests/game/test_autosave.gd` (`const PlayerInput := preload("res://tests/helpers/player_input.gd")`): a local `_main_with_save() -> Main` instantiates `res://game/main.tscn`, sets `save_path = "user://test_autosave.json"` before `add_child_autofree(m)`. Delete the file in `before_each` and `after_each` via `DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_autosave.json"))` when it exists.
- `test_design_comes_back_after_a_reload`: add an app and a db by clicking the palette buttons (`BuildView/Layout/Palette/app` and `.../db` — real clicks via `PlayerInput.click_control`, as the palette buttons take focus and hand it back). Await 3 frames after `add_child` before clicking, like the drag tests do. Wire client -> app -> db by dragging port to port (`global_position + get_output_port_position(0)` to `global_position + get_input_port_position(0)`, the pattern at `test_build_view.gd` L48-69). Click the app node's `CountRow/Plus` with a real click. Drag the db by its title bar (grab `global_position + Vector2(30.0, 10.0)`, the pattern at L99-117). Await at least 0.7 s (the 0.5 s tick), keep the first design's `var saved: Dictionary = _build.design.to_dict()`, then free that Main. A second Main (same save path) has `parse_json(FileAccess.get_file_as_string(path)).dict() == design.to_dict()`, the app node's `CountRow/Count` shows `"2"`, and Launch is enabled.
- `test_bad_or_empty_save_opens_the_starting_canvas`: twice — once with a corrupt file (`FileAccess.store_string("not json")`), once with a valid save whose `nodes` is `{}` (`JSON.stringify({"version": 1, "nodes": {}, "edges": []})`) written before creating Main — the design holds only `client_1` and no edges.
- `test_saving_is_off_by_default_in_tests`: a Main without a path set (the `_main()` pattern) has `save_path == ""`.
- `factory test tests/game/test_autosave.gd` and `factory test tests/game/test_main_flow.gd` must pass, then the full gate

## Constraints
- Tests perform player actions (clicks, drags, keys) with `tests/helpers/player_input.gd`. Never emit a signal or call a handler in their place.
- Expected size: ~80 changed lines across 4 files (`game/main.gd`, `tests/game/test_autosave.gd`, the 2 docs) plus `.uid` files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/`

## Out of scope
- Saving run state, and changing Retry
