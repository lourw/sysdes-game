## Goal
Create the node with an empty pool, then reuse the existing provisioning for its first server.
## Read first (only these)
- `sim/simulator.gd` (`queue_action`): refusals
- `sim/simulator.gd` (`_make_operation`): how `add_app` picks its Operation
- `sim/simulator.gd` (`_init`): how a node gets its ComponentSim and cost entry
- `sim/simulator.gd` (`remove_node_now`): what removal cleans up
- `sim/operations/provision_operation.gd`: boots, charges and joins one server
- `sim/components/registry.gd`: `TYPES`
- `tests/sim/test_provision_types.gd`: style
## Do
- Action shape: `{"kind": "add_node", "node": id, "type": type, "props": {"size": ..., "config": ..., "position": ...}}`.
- Refuse at queue time, also counting queued `add_node` actions: "Node already exists", "Unknown component" (not in `TYPES`, or `client`), "Only one primary database can take writes" (a second `db`).
- When applied: add the node to the live design with count 1, create its ComponentSim, set `model.servers` to 0 and its `_node_costs` entry to 0.0. Then return the same Operation `add_app` would, which charges one server now and adds it after the boot time.
- In `docs/03-simulation-model.md` section 7b, extend the "Provision node" row with the action name and that it starts unwired.
## Verify
- In `tests/sim/test_provision_types.gd`: `test_new_cache_bills_now_and_serves_after_boot` (600 ticks/month; adding a cache S, $40, makes the burn per tick rise by `40.0 / 600.0` on the first tick; `servers` is 0 through tick 29 and 1 at tick 30); `test_add_node_refusals` (all three reasons, and nothing reaches `action_log`); `test_removing_a_booting_node_stops_its_cost`.
- The full gate must pass, including the replay tests.
## Constraints
- Expected size: ~60 changed lines plus tests. Don't touch `sim/operations/` or `game/`.
