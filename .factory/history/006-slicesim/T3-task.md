## Goal
Actions are logged and applied on the next tick, so runs replay exactly.
## Read first
- `docs/03-simulation-model.md:13-27`: action log
- `docs/02-core-loop.md:112-121`: boot times
- `sim/simulator.gd`
## Do
- `queue_action(action: Dictionary)`: applied at the start of the next `step()` and appended to `action_log` as `[tick, action]`.
- Action `{kind: "add_app", node: id}`: after 60 ticks the node's server count rises by 1. Its cost starts right away. Expose `booting: [ticks_left, ...]` in the node's snapshot dict.
- Use one `RandomNumberGenerator` seeded from `rng_seed`. Never use global random functions.
## Verify
- `test_new_app_serves_after_60_ticks`, `test_booting_app_costs_money`, `test_replayed_action_log_is_identical` (compare JSON of every `to_dict()`).
## Constraints
- ~70 lines across 2 files. Full operations come in milestone 2.
