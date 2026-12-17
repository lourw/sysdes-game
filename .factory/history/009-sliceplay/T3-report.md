Status: done
Gate: PASS (lint, test)
## Changed
- `game/build/component_node.gd`: added `add_server_pressed(id)` signal and a hidden-by-default `AddServer` ("+ server") button on app nodes, shown via new `set_running(true)`; `show_metrics` appends `booting <n>s` from the snapshot's `booting` list while servers are provisioning.
- `game/run/run_view.gd`: `_spawn_nodes` connects `add_server_pressed` and enables the button on run nodes; new `_on_add_server_pressed` calls `_sim.queue_action({kind = "add_app", node = id})` so the simulator logs and applies it next step (§1 replay rule).
- `game/build/build_view.gd`: new `set_locked(locked)` — drops the GraphEdit's mouse input and guards `add_component`, `_delete`, `_on_connection_request`, `_on_disconnection_request` via a `_locked` flag (GraphEdit's `editable`/`override_editable` are not assignable in this 4.7 build, so the lock is enforced on the Design-mutating handlers).
- `game/main.gd`: `_set_state` calls `_build.set_locked(next != "build")` — editing is frozen for the whole run and reopens on result/retry.
- `tests/game/test_main_flow.gd`: added `test_add_server_queues_action_and_shows_countdown`.
## Tests
- `test_add_server_queues_action_and_shows_countdown` in `tests/game/test_main_flow.gd`: proves the app node offers "+ server" during a run, one click queues exactly one `add_app` action naming `app_1` on the simulator's action log, the node's metrics label shows the `booting <n>s` countdown from the snapshot, and a `connection_request` emitted during the run leaves the design's edges unchanged (graph editing disabled).
- Full file (5 tests) passes; `factory gate --item 9 --task 3` PASS on lint and test.
## Follow-ups
- The boot countdown shows only the first pending server per node (`booting[0]`); showing all (e.g. "booting 60s, 42s") is a UI nicety the packet didn't specify.
- BuildView line count grows to ~150; main.gd remains 103 lines — both over the earlier ~80 target, restructuring out of scope.
- Boot is 60 ticks = 60s per docs/02-core-loop.md ("Add an app server | 60s"), so the countdown reads 60s at first, not the packet's illustrative 42s.
