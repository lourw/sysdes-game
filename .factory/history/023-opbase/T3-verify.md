Verdict: PASS

## AC check
- AC3: ✅ `test_remove_stops_cost_next_tick` (test_remove_operation.gd:21): hand-computed
  50/600 per-tick burn; asserts tick-1 cash == tick-0 cash (zero burn), node gone from
  snapshot, client retained, operations empty, action logged at tick 1, tick 2 still free.
  Breaks if cost, graph presence, or op lifecycle regress.

## Evidence
- `factory test` on test_remove_operation.gd, test_operations.gd, test_simulator.gd: all PASS.
- `factory gate --item 23 --task 3` (lint, test): PASS.
- Packet items 1-4 all present: remove_operation.gd matches packet verbatim;
  _make_operation gates on _sims.has(id) with log-only fallback; both guards in
  _advance_operations (simulator.gd:121,123); ProvisionOperation tracks _charged and
  overrides on_cancelled; docs/03 §7b row added after Provision node.
- Ordering is correct: _apply_actions -> start() removal -> version bump -> topo
  recompute (simulator.gd:140-143) precedes the forward loop, so no stale _order.
- Double-refund traced: remove while provisioning boots refunds the whole bucket via
  remove_node_now; the later on_cancelled finds no _node_costs entry and skips
  (simulator.gd:88-89). test_remove_cancels_booting_provision pins cash equality, so a
  double refund would fail it.
- Fix-1 (_node_costs buckets) is a sound deviation from the packet's wording: the
  packet's `monthly_cost * count` refund formula leaks the cost of completed provisions
  (add_server mutates model.servers, not design count). The added regression test
  test_remove_after_completed_provision_stops_all_cost proves the leak is closed.

## Findings
- [nit] Packet said "change add_running_cost / add remove_running_cost(amount)"; the
  builder instead re-signatured the existing charge_running/remove_running and added
  bucket tracking. Justified (fixes the phantom-cost bug above), all callers updated,
  documented in comments — no action needed, but the packet/doc wording diverges.

VERDICT: PASS
TASK: T3
BLOCKING: 0
TOP: none
