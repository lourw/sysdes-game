Verdict: PASS

## AC check
- AC1: ✅ test_design_comes_back_after_a_reload builds a design with real clicks/drags (palette, port-to-port wires, CountRow/Plus, title-bar drag), waits past the 0.5 s tick, asserts the file exists, frees Main, then asserts on a second Main that the file equals the restored design re-encoded (covers positions/counts/edges), node count matches, app Count shows "2", and Launch is enabled. Not tautological: a broken restore (else-branch) yields a client-only design and fails parsed==restored, the app2 lookup and the Launch assert.
- AC2: ✅ test_bad_or_empty_save_opens_the_starting_canvas covers corrupt ("not json") and valid-but-empty-nodes saves → exactly client_1, no edges, no script errors (GUT fails on errors). Missing save is covered by the reload test's first Main (before_each deletes the file). Wrong-version reads null in DesignStore._build (game/design_store.gd:44-45, tested at tests/game/test_design_store.gd:47) and takes the identical `saved == null` fallback branch in game/main.gd:44-49 that the corrupt test exercises.
- AC3: ✅ game/main.gd:15-16 defaults save_path to "" when DisplayServer.get_name() == "headless"; _save_design returns on empty path. test_saving_is_off_by_default_in_tests asserts save_path == "" and no file after 0.75 s. All other game tests use the default, so nothing touches a player's save.

Ran: factory test tests/game/test_autosave.gd (3/3 pass, verified in log), factory test tests/game/test_main_flow.gd (pass), factory gate --item 97 --task 3 (PASS lint, PASS test).

## Findings
- [nit] `tests/game/test_autosave.gd:76-88`: the reload test never asserts the db's position actually moved from its spawn point before saving; if the drag silently failed, file-vs-restored would still match. Position-drag-sync is proven separately at tests/game/test_build_view.gd:134-145, so the behavior is covered across the suite, just not end-to-end here.
- [nit] `tests/game/test_autosave.gd:4`: header says "wrong-version" is covered here; it is actually covered in tests/game/test_design_store.gd:47.
- [nit] Diff is 162 insertions vs the packet's ~80 estimate; the excess is the packet-specified test file (126 lines). No scope creep: only main.gd, 2 docs, the test + .uid touched; sim/, addons/, game/run/ untouched; no new signals; static types used.

Implementation matches the packet: save_path settable before enter_tree and read in _ready; show_design path with _last_saved seeded to encode(saved) so a restore does not rewrite; 0.5 s poll Timer (mirrors _status_timer) plus _save_design() after the launch guard while state is still "build"; write gated on text difference and on DesignStore.write success.
