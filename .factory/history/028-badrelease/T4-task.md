## Goal
During a canary's 5% and 25% stages, the bad release must hurt only the canary share (AC1): the single mixed pool carries an error rate blended by the same weight w that blends μ, so a 5% canary of a 40%-error release hurts 2% of traffic (docs/03:300-301). Depends on T1 (`Release.error_rate`, `NodeModel.error_rate`).

## Read first (only these; use the line ranges)
- `sim/operations/canary.gd` (whole, 66 lines): `_mu_old` capture in `start`, `_blend(sim, w)` (64-66), `halt` (54-61), the 100% landing (41-45).
- `sim/simulator.gd:234-243`: `mu_of` / `set_mu_value` — mirror these two helpers exactly.
- `sim/node_model.gd` top fields: `error_rate` is set, not blended, by `apply_to` (T1).
- `tests/sim/test_canary_deploy.gd:1-58`: LEVEL, deploy-action style, and the stage timeline (5% from tick 1, 25% from tick 66, lands tick 131).

## Do
- `sim/simulator.gd`: next to `set_mu_value`, add
  `func error_rate_of(id: String) -> float:` returning `_sims[id].model.error_rate`, and
  `func set_error_rate(id: String, value: float) -> void:` setting it.
  Copy `set_mu_value`'s doc-comment shape (Public: Operation calls it; the names dodge the private-helper ban noted there).
- `sim/operations/canary.gd`:
  - `var _err_old: float = 0.0  # pool error rate before the blend, to restore`.
  - In `start`, before `_blend`: `_err_old = sim.error_rate_of(node)`.
  - In `_blend(sim, w)`, after the μ line: `sim.set_error_rate(node, _err_old * (1.0 - w) + w * _release.error_rate)` — the same weighted old/new split as μ (docs/03:300).
  - In `halt`: `sim.set_error_rate(node, _err_old)` next to the μ restore.
  - At 100% (lines 41-45): `sim.set_error_rate(node, _err_old)` next to `sim.set_mu_value(node, _mu_old)`, before `sim.apply_release` (which then lands the full rate bit-exactly).

## Verify
- Add two tests to `tests/sim/test_canary_deploy.gd` using a new local LEVEL `{"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9, "starting_cash": 1000.0, "revenue_per_request": 0.0, "ticks_per_month": 600.0}` and a graph client → app `{"size": "S"}` → db `{"size": "M"}` (rate 100 ≪ capacity, and the db sink keeps unroutable traffic out of the error count — project lesson). Release: `{"name": "v2.2-bad", "error_rate": 0.4}` (no cpu_reduction → μ untouched). Seed 12345.
- `test_canary_bad_release_scales_with_stage` (AC1): step tick 0 (clean: `app.error_rate ≈ 0.0`); queue the canary deploy; tick 1 (5% stage): `app.error_rate ≈ 0.02` (= 0.05 × 0.4), `app.errored ≈ 2.0`, headline `s.error_rate ≈ 0.02` — the 5% canary hurts 5% of the release's damage, not all of it. Step 65 more ticks → tick 66 (25% stage): `app.error_rate ≈ 0.1`. Step 65 more → tick 131 (landed): `app.error_rate ≈ 0.4`. `assert_almost_eq(..., 0.0001)`.
- `test_halt_clears_canary_errors`: deploy; at tick 1 queue `{"kind": "halt_deploy", "node": "app"}`; step → tick 2 `app.error_rate ≈ 0.0` and `app.errored ≈ 0.0`; a few more ticks stay 0 (release never lands).
- `factory test tests/sim/test_canary_deploy.gd` must pass (existing tests too), then the full gate (`factory gate`).

## Constraints
- Expected size: ~12 changed lines across 2 sim files + ~40 test lines. Much bigger → stop and report.
- Deterministic; no new RNG draws.
- Don't touch: `sim/release.gd`, `sim/node_model.gd`, `sim/operations/halt_deploy.gd` (it already delegates to `CanaryDeploy.halt`), rolling/big-bang (they land the full rate through `apply_release` — correct as-is), `game/`, docs.

## Out of scope
- Blending errors by batch during a rolling deploy (the sim lands rolling effects at the end, μ included).
- Auto-halt at an error threshold (docs/02:130 "can auto-halt" is later).
