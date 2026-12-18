## Goal
Create `sim/tracers.gd`: a pure module that samples the tick's 200 tracer requests (docs/03-simulation-model.md §6) — each walks the graph picking branches in proportion to the tick's flow split, accumulating per-node time and edge latency, and is tagged with an endpoint. Tested by calling it directly; no simulator wiring yet (that is T4).

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:237-246`: the spec — 200 tracers/tick, branch by flow split, node time = service + exponential wait (mean = node's wait), +1ms per edge.
- `sim/simulator.gd:96-138`: what the caller will pass — `snap.nodes[id]` has `"wait"` and `"rate"` (NodeModel.step dict), `snap.edges["from>to"]` has the edge's req/s (the flow split).
- `sim/components/component_sim.gd:7-8,24-25`: `base_latency` (seconds) and `is_source()` on each sim.
- `sim/design.gd:56-57`: `downstream(id) -> Array[String]`.
- `tests/sim/test_simulator.gd:1-45`: style for building Design + sims; `ComponentRegistry.create(type, node_dict, level)` as in `simulator.gd:32`.

## Do
Create `sim/tracers.gd`, `class_name Tracers extends RefCounted`, with:
- `const COUNT := 200` and `const EDGE_LATENCY := 0.001`  # s, within-region edge, docs/03:243
- `static func sample(design: Design, sims: Dictionary, nodes: Dictionary, weights: Dictionary, endpoints: Array, rng: RandomNumberGenerator) -> Dictionary` returning `{"totals": Array, "endpoints": Array, "visits": Dictionary}`:
  - `totals[j]` = tracer j's end-to-end seconds; `endpoints[j]` = its endpoint index (`-1` when `endpoints` is empty); `visits[id]` = how many tracers entered node id.
  - Start nodes: every id with `sims[id].is_source()`. Split COUNT of them across sources proportional to `nodes[id]["rate"]` (largest-remainder, insertion order breaks ties; if total rate is 0, split evenly).
  - Each tracer first draws its endpoint: cumulative `float(ep.get("share", 0.0))` normalized by the sum (all `-1` if the sum is `<= 0.0`), one `rng.randf()` draw.
  - Walk from the start node: add `sims[id].base_latency` plus an exponential draw with mean `float(nodes[id]["wait"])` — use `-m * log(1.0 - rng.randf())` and `0.0` when `m <= 0.0`. Then let `downs = design.downstream(id)`; if empty, stop. Weight each `d` by `float(weights.get("%s>%s" % [id, d], 0.0))`; if the weight sum is `<= 0.0`, stop (nothing flows). Else pick proportionally with one `rng.randf()`, add `EDGE_LATENCY`, continue. The design is acyclic (design.gd:41), so no loop guard is needed.
  - Increment `visits[id]` on entry to each node, start included.
Draw order: tracers in index order, hops in `downstream()` order — the run must be reproducible from the rng seed alone.

## Verify
Add `tests/sim/test_tracers.gd` (GUT, see test_simulator.gd style). Build the design `client -> lb -> {app0, app1} -> db` like `test_simulator.gd:20-32`, build `sims` via `ComponentRegistry.create` per node, and hand-make `nodes`/`weights` matching 400 req/s in: rates 400 client/lb/db, 200 per app; waits 0 except 0.1 on both apps; weights `client>lb` 400, `lb>app0` 200, `lb>app1` 200, `app0>db` 200, `app1>db` 200. Tests:
1. `test_split_proportional_to_flow`: `totals.size() == 200`; `visits["client"] == 200`, `visits["db"] == 200`; `visits["app0"] + visits["app1"] == 200` and each in `[75, 125]` (seed 7).
2. `test_times_match_hand_math`: every total `>= 0.044` (lb 0.001 + app 0.02 + db 0.01 + 3 edges × 0.001); mean total in `[0.115, 0.175]` (0.044 + mean wait 0.1, 200 samples).
3. `test_deterministic`: same seed twice → identical `totals`; seeds 7 vs 8 → different.
4. `test_endpoint_attribution`: `endpoints = [{share 0.7}, {share 0.3}]` → index 0 count in `[120, 160]`, index 1 in `[40, 80]`; `endpoints = []` → every index `-1`.
`factory test tests/sim/test_tracers.gd` must pass, then the full gate.

## Constraints
- Expected size: ~75 changed lines across 2 files (+ the `.uid` Godot generates for the new script — commit it). Stop and report if much bigger.
- `sim/` is pure `RefCounted`; static types everywhere; no global `randf()`/`randi()` — the rng is passed in.
- Don't touch: `sim/simulator.gd`, `sim/snapshot.gd`, `game/`.

## Out of scope
- Simulator wiring and Snapshot fields (T4). Percentile math (T2). Per-endpoint aggregation (T3). Per-hop path recording and tracer timeouts (docs/03:244) — do not implement.
