## Goal
The first live operation works from the UI.
## Read first
- `game/run/run_view.gd`
- `sim/simulator.gd` (`queue_action`)
- `game/build/component_node.gd`
## Do
- During a run, App nodes show `+ server`. It calls `simulator.queue_action({kind = "add_app", node = id})`.
- Show `booting 42s` per pending server, read from the snapshot's `booting` list.
- Editing the graph is disabled while running.
## Verify
- In `tests/game/test_main_flow.gd`: `test_add_server_queues_action_and_shows_countdown`.
## Constraints
- ~50 lines across 3 files.
