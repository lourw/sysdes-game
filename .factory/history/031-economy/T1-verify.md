Verdict: PASS

## AC check
- AC3: ✅ test_economy.gd:55 test_booting_server_and_queue_charged proves it end-to-end
  (cash = 100 − 170/600 − msgs*0.40/1e6, so booting server's extra $50 AND queue
  messages both billed; assert_gt(msgs, 0) blocks the vacuous case). CDN GB proven
  by test_cdn_usage + test_cdn_charged_in_a_run (0.076 GB × $0.08 off cash in a real
  Simulator.step). Running-cost burn by test_running_costs_burn. None tautological:
  dropping the boot add in _apply_actions (simulator.gd:57) yields 120≠170; dropping
  usage_charge yields cash high by 0.00608/0.0002.

## Packet compliance
- economy.gd matches spec exactly (fields, defaults, settle formula, static
  usage_charge; name avoids the `_cost(` ban; test_simulator_has_no_type_checks green).
- queue.gd: PRICE_PER_M_MSGS=0.40, msgs_served meter, report() overrides the base
  `{}` contract (component_sim.gd:56) correctly; simulator merges it into the
  snapshot (simulator.gd:156-158), which test 5 reads.
- simulator.gd: _econ created in _init BEFORE the node loop (line 33); both monthly
  accumulators and the settle site converted; local tpm dropped; snap.cash from
  _econ.cash; no `_cash`/`_monthly` references remain anywhere (grep).
- Meters are fresh when settle runs: report() fires for every sim in the forward
  pass (~line 156) before settle (line 204) in the same tick.
- Scope: 4 files + the 2 required .uid files; no forbidden paths touched. Purity,
  determinism, static types hold. `factory test tests/sim/test_economy.gd` PASS;
  `factory gate --item 31 --task 1` PASS (lint, test). Existing cash tests in
  test_simulator.gd untouched and green.

## Findings
- [nit] Packet staleness, not a defect: the Do section's "Operation surcharge loop
  (extra)", "patch penalty", and "`_node_costs` refund logic" (and the named
  boot/remove/blue-green/patch-deadline tests) do not exist anywhere in this repo
  (zero rg hits). Builder correctly did not invent them; settle's `+ extra` term is
  moot. A future packet touching step()'s economy block should be re-grounded.

VERDICT: PASS
TASK: T1
BLOCKING: 0
TOP: none
