Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: fix the remove-refund leak (blocking finding). Added `_node_costs: Dictionary` (id -> $/month the node added to `_monthly`), seeded per node in `_init`. `charge_running` now accumulates into the node's bucket; `remove_running(id, amount)` takes the id and is a no-op once the bucket is gone (so a booting op cancelled after `remove_node_now` never double-refunds — the ordering the finding warned about); `remove_node_now` subtracts and erases the node's *entire charged bucket* instead of `monthly_cost × design count`, so completed provisions (whose `add_server` never touched design count) are un-billed too.
- `sim/operations/provision_operation.gd`: `on_cancelled` calls `sim.remove_running(node, _charged)` (new id arg).
- `tests/sim/test_remove_operation.gd`: added `test_remove_after_completed_provision_stops_all_cost` — add_app, run to tick 65 (op completes, `_monthly` = 100 with design count 1), remove at tick 66: node gone, `operations` empty, cash frozen for two ticks (±0.0001). Pre-fix this left a 50/600-per-tick phantom burn and fails.
## Tests
- `test_remove_after_completed_provision_stops_all_cost` in `tests/sim/test_remove_operation.gd`: proves AC3 for a node whose provision completed (the blocking scenario); fails on the old refund formula.
- `factory test`: test_remove_operation.gd (4/4, new test confirmed executed in the log), test_operations.gd, test_simulator.gd all PASS; `factory gate --item 23 --task 3` PASS (lint, test).
## Follow-ups
- None. Docs row (docs/03 §7b "Remove node") already matched the fixed behavior; no doc change needed.
