## Goal
Give a Release an `error_rate`: a scripted bad release makes the node that ran it error X% of the requests it serves (docs/03:301). The rate lands wherever `apply_release` lands (big-bang, blue-green, rolling, canary@100%), so this task alone makes big-bang bad releases hurt 100% of the node's traffic.

## Read first (only these; use the line ranges)
- `sim/release.gd` (whole, 39 lines): the Release value type — fields, `from_dict`, `apply_to`, `undo`.
- `sim/node_model.gd:22-68`: `step()` — where throughput is computed and the result dict is built. Note the `capacity <= 0` early return at 25-33.
- `sim/simulator.gd:245-292`: forward loop — `errors += float(res["dropped"])` (line 264) and how `res["throughput"]` is split to downstream edges (281-286).
- `sim/simulator.gd:345-381`: `_backward_pass` — `own_errors` (line 371) and per-node `error_rate`.
- `tests/sim/test_backward_pass.gd:9-20`: LEVEL + `_chain()` graph pattern to copy (graph must end in a `db` — project lesson).
- `tests/sim/test_big_bang.gd:22-40`: deploy-action test style to copy.

## Do
- `sim/release.gd`: add `var error_rate: float = 0.0` (fraction of requests on this version that fail). Add a third `_init` param `p_error_rate: float = 0.0`. In `from_dict` read `d.get("error_rate", 0.0) as float`. In `apply_to`, after the μ line, add `model.error_rate = error_rate` — set, not blend; `undo()` builds a Release whose `error_rate` defaults to 0.0, so applying an undo clears it. No other `undo()` change.
- `sim/node_model.gd`: add `var error_rate: float = 0.0` next to `capacity_scale`. In `step()`: compute `var served: float = minf(rate + drained_rate, capacity)`, then `var errored: float = served * error_rate` and `served -= errored`; return `served` under `"throughput"` and add `"errored": errored`. Errored requests still consumed capacity (like timeouts, docs/03:210) — they just never go downstream. Also add `"errored": 0.0` to the `capacity <= 0` early-return dict (lines 25-33) or the simulator's `float(res["errored"])` crashes on a crashed node.
- `sim/simulator.gd`: line 264 becomes `errors += float(res["dropped"]) + float(res["errored"])`; in `_backward_pass` line 371 becomes `var own_errors: float = float(node["dropped"]) + float(node["errored"])`. Nothing else: the unroutable branch (278/373) now counts the reduced throughput, which is correct.

## Verify
- New `tests/sim/test_bad_release.gd`, `extends GutTest`. LEVEL: `{"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9, "starting_cash": 1000.0, "revenue_per_request": 0.0, "ticks_per_month": 600.0}` (no noise → deterministic). Graph: `_chain()` client → app `{"size": "S"}` → db `{"size": "M"}` (copy test_backward_pass:13-20). Seed 12345.
- Test 1 `test_clean_release_errors_nothing`: one `sim.step()` → `float(s.nodes["app"]["errored"]) == 0.0` and `float(s.nodes["app"]["error_rate"]) == 0.0`.
- Test 2 `test_bad_release_big_bang`: step once, then `sim.queue_action({"kind": "deploy", "node": "app", "strategy": "big_bang", "release": {"name": "v2.2-bad", "error_rate": 0.4}})`; step. Hand-computed (rate 100, no drops: app capacity ≫ 100, db gets only 60): `s.nodes["app"]["errored"] ≈ 40.0`; `s.nodes["app"]["error_rate"] ≈ 0.4`; `s.error_rate ≈ 0.4` (emitted 100); `s.edges["app>db"] ≈ 60.0` (errors never reach the db). Use `assert_almost_eq(..., 0.0001)`.
- `factory test tests/sim/test_bad_release.gd` must pass, then the full gate (`factory gate`).

## Constraints
- Expected size: ~15 changed sim lines across 3 files + ~45 test lines. Much bigger → stop and report.
- Deterministic only — no RNG draws.
- Don't touch: `sim/operations/*` (blue-green/rolling/canary call `apply_release` and inherit the rate), `sim/snapshot.gd`, `sim/events.gd`, `game/`, docs (docs/03:301 already specifies this).

## Out of scope
- Canary-stage blending (T4 makes 5% canary hurt 5%).
- Rollback (T2), patch deadlines (T3).
- Per-endpoint or per-class error attribution; retry storms.
