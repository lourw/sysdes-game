Verdict: PASS

## AC check
- AC2: ✅ `test_restore_keeps_writes_failing_until_window_ends` pins all three facts: db error_rate 0.0 at s49, 1.0 for every tick of [50,230) (window semantics `[at, at+duration)` verified in sim/events.gd:38-47; capacity-0 branch returns dropped=rate → error_rate 1.0, sim/node_model.gd:24-34), then 0.0 with rho≈0.4 at s230 (crash_ended revive edge, sim/simulator.gd:186). Mutation: dropping the revive fails at s230; not zeroing capacity fails at s50; an ungated failover op would recover at s80 and fail the 1.0 assertions.
- AC2 (no failover op): ✅ `test_restore_creates_no_failover_operation` checks `sim.operations.is_empty()` over ticks 50..230. Same field test_failover.gd:42 proves surfaces a FailoverOperation, and the op is appended at the crash_started edge before step() returns, so a no-standby bug would be caught at tick 50. Not tautological.
- AC2 (not a player action): ✅ weak-by-construction — `action_log` only grows in `_apply_actions` (sim/simulator.gd:52) — but this is the exact assertion the packet specifies.
- Docs: ✅ one bullet appended under `### Failover` (docs/02-core-loop.md:149), wording matches the packet.

## Scope / hygiene
- Diff is docs + test + test .uid only; 0 sim lines, per the constraint. No debug code; static types match test_failover.gd style. Graph/level/seed match the packet exactly (same as test_failover.gd minus `standby`).

## Findings
- [nit] `tests/sim/test_db_restore.gd:64`: `action_log.is_empty()` can only fail if an automatic path ever logs to the action log; it passes vacuously today. Packet-mandated, so kept; no action required.

## Tests
- `factory test tests/sim/test_db_restore.gd`: PASS
- `factory gate --item 30 --task 3`: PASS (lint + test)
