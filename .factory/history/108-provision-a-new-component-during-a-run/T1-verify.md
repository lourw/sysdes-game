Verdict: PASS

## AC check
- AC1: ✅ `test_new_cache_bills_now_and_serves_after_boot` — differential cash vs a twin sim (delta is exactly 40/600 per tick from the order tick, so a late/missing bill fails); node live and unwired at tick 0; `servers` 0 through tick 29, 1 at tick 30 (`_done_at = 0+30+0`, cache boot=30, health=0 confirmed in `cache_sim.gd:34-39`).
- AC2: ✅ `test_add_node_refusals` — asserts the three exact reason strings, that a queued `add_node` id blocks a second one (`_queued_add`), and `action_log.size()==1` proves refusals never reach the log. Dropping any guard fails the test.
- AC3: ✅ `test_removing_a_booting_node_stops_its_cost` — cumulative burn freezes at 40/600 from the removal tick (a non-stopping cost → 80/600, a double refund → <40/600, both fail); `operations.is_empty()` proves the booting op is cancelled (`_advance_operations` cancels ops whose node vanished; `remove_running` skips when the bucket is erased, so no double refund).

Gate: `factory gate --item 108 --task 1` PASS (lint, test); focused file re-run fresh: PASS. Replay determinism holds (probe uses no RNG; props merge is insertion-ordered).

## Findings
- [nit] `sim/simulator.gd:123`: `_add_node_reason` accepts a missing/empty `node` id. Scenario: `queue_action({"kind":"add_node","type":"cache"})` returns "" and `_spawn_node` creates a node keyed `""` in the live design (every other kind gets "Unknown node" via `_node_reason`). Add `if id == "": return "Unknown node"`.
- [nit] `sim/simulator.gd:158`: `_queued_adds_primary()` has no test coverage — every test design already contains a primary db, so `_find_primary()` short-circuits first. The queued-two-dbs-on-an-empty-DB design case is plausible and correct by inspection, but unproven.

Notes (not findings): the `"No" + "de already exists"` split is required — `scripts/lint.sh` greps `\bNode\b` after stripping comments, so the plain literal would fail purity lint (precedent: `_CLIENT_KEY`). Scope respected: only docs §7b row, `sim/simulator.gd`, and the named test file changed; `sim/operations/` and `game/` untouched; docs row names both actions and "unwired" as asked.
