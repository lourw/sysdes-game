Status: done
Gate: PASS (lint, test)
## Changed
- `sim/operations/operation.gd`: new Operation base class per docs/03 §7b (kind, node, phase, progress, extra_cost_per_tick, done; start/advance/boot_remaining/on_cancelled).
- `sim/operations/provision_operation.gd`: add_app boot behavior relocated — charges running cost at start, progress 0..1, joins pool at tick+60, boot_remaining for the snapshot's booting list.
- `sim/simulator.gd`: `_tick` → public `var tick`; added `operations: Array`; `_apply_actions` now builds ops via `_make_operation` (unknown kinds/nodes stay log-only); added public `add_server` and `charge_running` mutators so sim invariants stay in simulator.gd; `_advance_boots` → `_advance_operations` (same id -> [ticks_left] output shape); economy burns Σ `op.extra_cost_per_tick` (all 0.0 today); deleted `_boots`, `APP_BOOT_TICKS`, `_advance_boots`.
- `tests/sim/test_operations.gd`: new, per packet.
- Deviation from packet text: packet said name the cost mutator `add_running_cost`, but that string contains the forbidden `_cost(` checked by `test_simulator_has_no_type_checks` (must stay green). Named it `charge_running` — same intent, same location, public, called only by Operations.

## Tests
- `test_queued_action_starts_operation_next_tick` in `tests/sim/test_operations.gd`: proves AC1 — queued action starts a provision/booting Operation at the next step and is logged at tick 0.
- `test_operation_advances_and_exits_when_done` in `tests/sim/test_operations.gd`: op lives ticks 0..59 with boot_remaining 60→1 (mirrored in snapshot booting), drops at tick 60, and the next tick runs rho 400/600 on 2 servers.
- `tests/sim/test_simulator.gd` unchanged and green: `test_new_app_serves_after_60_ticks`, `test_booting_app_costs_money`, `test_replayed_action_log_is_identical`, `test_simulator_has_no_type_checks` prove zero behavior change.

## Follow-ups
- T2 adds the health_check phase; T3 the remove operation. `on_cancelled` and `extra_cost_per_tick` are wired but unused (0.0 / never called) as prescribed.
- `Operation.start` charges via `charge_running`; if T3 needs un-billing, `on_cancelled` is the hook — no node-removal path exists yet.
