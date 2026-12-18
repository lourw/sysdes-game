Verdict: PASS

## AC check
- AC1: ✅ `test_queued_action_starts_operation_next_tick` (tests/sim/test_operations.gd:20) asserts operations is empty before stepping, then exactly 1 op with kind=="provision", phase=="booting", and action_log[0] == [0, action] after one step. Dropping op creation or the log append in `_apply_actions` fails it. `test_operation_advances_and_exits_when_done` (test_operations.gd:35) adds the behavioral end-to-end proof: booting [60]→[1], op drops at tick 60, rho==400/600 with 2 servers at tick 61.

## Evidence
- `factory test tests/sim/test_operations.gd` PASS; `factory test tests/sim/test_simulator.gd` PASS (file untouched by the commit — boot/cost/replay tests at :127-187 green without edits, satisfying the identical-behavior constraint); `factory gate --item 23 --task 1` PASS (lint + test).
- Boot semantics match the deleted `_advance_boots` exactly: old join condition `done <= _tick` ≡ new `sim.tick >= _done_at` (sim/operations/provision_operation.gd:23); old `done - _tick` ≡ `boot_remaining` (provision_operation.gd:30); same id→[ticks_left] output shape (simulator.gd:_advance_operations). Action applied at tick T reports [60] in the same step, as before.
- Economy surcharge is a no-op today: extra sums `extra_cost_per_tick` (all 0.0) and is subtracted alongside `_monthly / tpm` (simulator.gd:211-218).
- `_tick` rename is complete: no stale `_tick` variable refs anywhere in sim/ or game/ (remaining matches are unrelated params/test names). `tick` is public and read by operations.
- Purity/static-typing hold: both new classes are RefCounted, no randf/randi/Node; loop vars typed (`for op: Operation in operations`). `make lint` gate covers purity.
- Scope clean: no health-check phase, no Snapshot/UI/docs changes; diff is 7 files, 164(+)/29(−), with all net-new logic inside the packet-dictated shapes.

## Findings
- [nit] `sim/simulator.gd:66`: packet specified `add_running_cost(id)`; implemented as `charge_running(id)` (used consistently at provision_operation.gd:19). Functionally identical, but downstream packets (T2/T3) written against the packet name will not find it. Fix: rename to `add_running_cost` or amend the packet.
- [nit] `sim/simulator.gd:_make_operation`: the unknown-kind/unknown-node "log-only" path has no regression test (pre-existing gap; packet's Verify listed only the two tests, both present). A one-line assert that `queue_action({"kind":"bogus"})` grows action_log but not operations would lock it in cheaply.
