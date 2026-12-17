## Goal
Add the backward pass (docs/03:136,168): after the forward pass, walk the topological order in reverse and give every node a `response_time` = its own latency + the traffic-weighted average response time of its downstreams, plus a propagated `error_rate`. AC2.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:136` ("Latency flows backward") and `:160-172` (per-tick order: backward pass after forward, before tracers/economy)
- `sim/simulator.gd:75-134` (post-T3): `step()` forward pass, `_p99` (reverse-order pattern to copy), edge keys `"%s>%s"`
- `sim/snapshot.gd:8`: nodes-dict comment to update
- `tests/sim/test_simulator.gd:35-51`: level/design fixtures and number style to copy

## Do (in `sim/simulator.gd`)
- Add `func _backward_pass(snap: Snapshot) -> void` and call it in `step()` right after the forward loop, before the `snap.error_rate = ...` line.
- In reverse `_order` (pattern of `_p99`, 124-133), for each id compute:
  - `w = float(snap.edges.get("%s>%s" % [id, d], 0.0))` per downstream `d`
  - `response_time = float(snap.nodes[id]["latency"]) + (Σ w·resp[d]) / Σ w` when Σ w > 0, else own latency only. DECIDED: no traffic → downstream term 0.
  - own errors = `dropped` + (`throughput` if the node has no downstream and `not _sims[id].is_sink()`, i.e. unroutable)
  - `error_rate = (own_errors + Σ w·err[d]) / rate` when node `rate > 0`, else 0.0
  - store `snap.nodes[id]["response_time"]` and `snap.nodes[id]["error_rate"]`; keep `resp`/`err` in local Dictionaries keyed by id.
- Do NOT touch `_p99` or the global `snap.error_rate` (they keep today's formulas; existing tests pin them).
- Update `snapshot.gd:8` comment: nodes dict also carries `response_time` and `error_rate`.

## Verify
- Add `tests/sim/test_backward_pass.gd` (extends GutTest; reuse the LEVEL/design style of test_simulator.gd:1-32):
  - chain client→app(S)→db(M), LEVEL 400 req/s read_share 0.9, tick 0 (read each `latency` from the same snapshot; those values are pinned by existing tests):
    `resp[db] == latency_db` (sink); `resp[app] == latency_app + resp[db]` (single downstream, weight 1); `resp[client] == resp[app]` (client own latency 0)
  - weighting: client→app(S)→{db(M), replica(M)}, read_share 0.9 → edges carry 1.2× and 1.0× of the even split, so hand-check `resp[app] ≈ latency_app + (1.2 * resp[db] + 1.0 * resp[replica]) / 2.2`
  - errors: client→app with no downstream, 100 req/s → `nodes["app"]["error_rate"] == 1.0` and `nodes["client"]["error_rate"] == 1.0` (propagated at weight 1); stable chain client→lb→app(S)→db(M) at 100 req/s → both 0.0
  - `assert_almost_eq(..., 0.0001)` everywhere
- `factory test tests/sim/test_backward_pass.gd`, then the full gate (existing simulator tests must stay green).

## Constraints
- Expected size: ~30 lines in `sim/simulator.gd`, 1 comment line in `snapshot.gd`, ~45 test lines. If much bigger, stop and report.
- Deterministic, static types, `sim/` pure. Game UI reads only existing keys, so no `game/` change is needed.

## Out of scope
- Changing `_p99`, global `snap.error_rate`, backpressure/`max_concurrency` (docs/03 §3 channel 3), retries, displaying response_time in the UI.
