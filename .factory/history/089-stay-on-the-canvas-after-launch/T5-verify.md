Verdict: PASS

## AC check
- AC1: ✅ `test_run_ends_in_result` (tests/game/test_main_flow.gd:94,103) asserts `m._build.visible` is true in run and result; :104-107 asserts every design node's own canvas component has a `Metrics` Label child at run end (fails if `_update_nodes` didn't call `show_metrics` on canvas nodes). `test_add_server_queues_action_and_shows_countdown` (:128-131) finds `CountRow/AddServer` on `m._build.component("app_1")` — proves "+ server" is created on the player's own node by `set_running(true)` in `start()` — and :140-145 asserts the live "booting" countdown renders on that same node. Focused runs: test_run_view 2/2, test_main_flow 6/6; `factory gate --item 89 --task 5` PASS (lint+test).

Packet Do items all present: `start(canvas, level, rng_seed)` stores `_canvas` and uses `canvas.design` (run_view.gd:32-34); `_spawn_nodes`/`_node_widgets`/`Nodes` node deleted (no code refs remain); guarded `add_server_pressed` connect (run_view.gd:44-45); `set_running(false)` at length (run_view.gd:59); `mouse_filter = 2` on RunView root (run_view.tscn:14) and Result (main.tscn:39); main.gd passes `_build` (:92), `_set_state` no longer touches `_build.visible` and shows `_run` for non-build (:125); doc row updated (docs/05-mvp-scope.md:60). Constraints held: sim/, addons/, dot_layer.gd untouched; new test code wires via `PlayerInput.drag`; diff 67+/50- is in the expected ~80 range.

## Findings (FAIL only if at least one is blocking)
- [nit] `game/run/run_view.tscn:14`: `mouse_filter = 2` (on root and on `Result` in main.tscn:39) has no test; reverting it leaves all tests green while the full-screen overlay swallows canvas clicks during run/result. Packet didn't require a test for it; a PlayerInput click-through assert in test_main_flow would close the gap.
- [nit] `tests/game/test_main_flow.gd:131`: the + server click is still `btn.pressed.emit()`, not a PlayerInput click. Pre-existing line (this commit only changed the lookup on :128 as the packet specified), but it predates the player-input constraint and is worth converting in a later task.

Not findings, verified safe: the `add_server_pressed` connect is guarded by `is_connected`, and Retry frees old nodes so re-runs can't double-connect; `_set_running(false)` only fires at length, which is the only way `main._finish()` is ever reached.
