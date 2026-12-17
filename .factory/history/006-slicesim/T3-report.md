Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `queue_action(action)` stages actions; at the start of the next `step()` each is appended to the public `action_log` as `[tick, action]` and applied (§1). `add_app` on node id: adds the server's §9 monthly cost to `_monthly` immediately and schedules `_boots` entry `done = tick + APP_BOOT_TICKS` (60, docs/02-core-loop.md); `_advance_boots()` increments `NodeModel.servers` when due and returns id → `[ticks_left, ...]`, exposed as `booting` in every node's snapshot dict (empty when nothing boots). Still one `RandomNumberGenerator` seeded from `rng_seed`; no global random calls.
- `tests/sim/test_simulator.gd`: three tests with hand-computed numbers.
## Tests
- `test_new_app_serves_after_60_ticks`: booting counts 60→1 over ticks 0–59 at 1 server (rho 400/300, backlog 6000); at tick 60 booting is empty, rho 400/600, backlog drains to 5800.
- `test_booting_app_costs_money`: queued server burns from tick 0 — cash 1000 − (50×2)/600 after tick 0, not 1000 − 50/600.
- `test_replayed_action_log_is_identical`: run of 70 ticks with actions queued at ticks 0 and 5; re-simulating design + level + seed + `action_log` gives byte-identical `JSON.stringify(to_dict())` at every tick, and the replayed log equals the original.
## Follow-ups
- Actions on unknown node ids are logged but otherwise ignored; validation belongs to the UI layer / later action kinds.
- Only `add_app` exists; other kinds from docs/02 (cache, replica, queue) are milestone 2.
- Docs/03 §1 already describes the action log as implemented, so no doc change was needed.
