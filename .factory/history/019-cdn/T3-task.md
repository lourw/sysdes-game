## Goal
Report `gb_served` (decimal GB) per CDN node per tick in the snapshot, so billing has its meter: edge hits × average asset size. AC3 only reports; charging cash is later economy work.

## AC (verbatim)
- AC3: The CDN reports GB served per tick for billing.

## Read first (only these; use the line ranges)
- `sim/components/cdn.gd` (from T1) — `hit_rate()` (lines 23-24); its model has μ INF (lines 19-20) so `throughput == rate` (`sim/node_model.gd:21-67`).
- `tests/sim/test_cdn.gd` (T1) — copy its design/level idiom: `Design` + `add_node`/`add_edge`, level `{"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0}`, `Simulator.new(d, level, 12345)`, one `sim.step()`.
- `sim/simulator.gd:99-140` — the per-node loop (`for id in _order`); `res` is this tick's `model.step()` dict and lands in the snapshot at `snap.nodes[id] = res` (line 116 — same Dictionary, so merging into `res` after that line still lands); `sim.warm(in_rate)` is the loop's last statement (line 140), run once per node, sinks included.
- `sim/components/component_sim.gd:52-53` — `warm()` hook style: base no-op, one subclass overrides.
- `sim/snapshot.gd:8-9` — `nodes` is id -> the node's metric dict; per-node extras (like `booting`) live there, so `to_dict()` needs no change.
- `docs/03-simulation-model.md` — §5 CDN row (line 231), cost table CDN row `$0.08/GB` (line 341), page-load asset example `{ "op": "static", "assets": 12, "kb": 80 }` (line 43), placeholder-notes style after line 344.
- Line numbers are the current branch (CDN lineage at 5248cb4). If a crash/degrade merge shifts them, anchor on the quoted code, not the numbers.

## Do
- `sim/components/component_sim.gd`: add a hook after `warm()` (before `outbound_shares`, current lines 56-57):
  `func report(_metrics: Dictionary) -> Dictionary:` returning `{}` — "per-tick extras merged into the snapshot's node dict; `_metrics` is this tick's `model.step()` result; only metered components override".
- `sim/simulator.gd`: inside the per-node loop, right after `sim.warm(in_rate)` (line 140), add:
  `var extra: Dictionary = sim.report(res)` and `if not extra.is_empty(): res.merge(extra)`. (`res` is already in `snap.nodes[id]`, so the merge lands in the snapshot.)
- `sim/components/cdn.gd`: add `const PRICE_PER_GB := 0.08` (docs §9 cost table) and `var gb_served: float = 0.0`; set `var avg_kb: float` in `_init` from `node.get("config", {}).get("avg_kb", 80.0)`; override:
  `func report(metrics: Dictionary) -> Dictionary:` → `gb_served = float(metrics.get("throughput", 0.0)) * hit_rate() * avg_kb / 1000000.0` then `return {"gb_served": gb_served}` (95% served at the edge is what the CDN bills; decimal GB).
- `docs/03-simulation-model.md` (same commit — docs are the source of truth): append to the §5 CDN row (line 231): `Edge hits are billed at an average asset size (default 80 KB, node config `avg_kb`); the MVP origin is the App Server (Object Storage is out of scope).` Add after line 344 (the cache-warming placeholder): `CDN default average asset: 80 KB, the docs:43 page-load example; 1 GB = 1e6 KB.`

## Verify
Add `tests/sim/test_cdn_billing.gd` (extends GutTest):
- `test_gb_served_reported_per_tick`: design client→cdn→app, level `{"curve": [[0, 1000.0], [300, 1000.0]], "read_share": 1.0}`. After one `sim.step()`: `snap.nodes["cdn"]["gb_served"] ≈ 1000.0 * 0.95 * 80.0 / 1000000.0` (= 0.076, hand-computed: 950 edge hits × 80 KB in decimal GB). Billing sanity, computed in the test: `0.076 * 0.08 ≈ 0.00608` dollars that tick.
- `test_no_cdn_no_gb_key`: client→app only → `snap.nodes["app"]` has no `"gb_served"` key (base `report()` stays `{}`; this test is the guard).
Then `factory test tests/sim/test_cdn_billing.gd`, then `factory test` and `factory gate`.

## Constraints
- Expected size: ~65 changed lines across 5 files (3-4-line hook in component_sim.gd, 2 in simulator.gd, ~8 in cdn.gd, ~30-line test, 2 doc lines). Much bigger → stop and report.
- Base `report()` must stay a no-op returning `{}` — every other component's snapshot must be unchanged (`test_no_cdn_no_gb_key` is the guard; `tests/sim/test_simulator.gd` only asserts keys are present, so it won't catch a spurious one).
- Deterministic: no RNG; `gb_served` derives only from this tick's throughput.
- New `.gd` file needs its sibling `.uid` committed (`godot --headless --import` once before committing).
- Do NOT touch cash/economy (`sim/simulator.gd:182-186`), the snapshot `to_dict()`, or `game/`.
- `report()` is called at exactly one site (the `warm()` line in the loop); do not call it from the backward pass or `to_dict()`.

## Out of scope
- Charging `$0.08/GB` to `_cash` (usage-cost economy is a later item; `PRICE_PER_GB` exists for it but stays unused here).
- Per-endpoint asset sizes from level `work` items (`kb` is ignored by `sim/endpoints.gd` today); region-aware pricing; UI billing display.
