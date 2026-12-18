## Goal
Call `Tracers.sample()` once per tick in `Simulator.step()` and expose the raw per-tick samples on `Snapshot`, so percentiles (T2) and the later dot layer can read them. Keeps the tracer draws on their own RNG stream derived from the run seed.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:76-151`: `step()` — `_backward_pass(snap)` is at line 139; after it, `snap.nodes` carries `"wait"` and `snap.edges` carries the flow split, which is exactly what Tracers wants.
- `sim/simulator.gd:25-38`: `_init` — where `_rng` and `Traffic` get seeded from `rng_seed`.
- `sim/traffic.gd:10-16`: pattern for a member `RandomNumberGenerator` seeded in `_init`.
- `sim/snapshot.gd` (all 24 lines): the fields and `to_dict()`.
- `sim/tracers.gd`: `Tracers.sample(design, sims, nodes, weights, endpoints, rng)` from T1 — returns `{"totals", "endpoints", "visits"}`.

## Do
- `sim/snapshot.gd`: add three fields with a short comment — `var tracer_totals: Array = []`, `var tracer_endpoints: Array = []`, `var tracer_visits: Dictionary = {}`. Do NOT add them to `to_dict()` (win checks don't need them).
- `sim/simulator.gd`: add `var _tracer_rng := RandomNumberGenerator.new()`; in `_init` set `_tracer_rng.seed = rng_seed ^ 0x54524143`  # own stream derived from the run seed (spec constraint) — distinct from `_rng`/Traffic so tracer draws never shift other streams.
- In `step()`, right after `_backward_pass(snap)` (line 139), call `Tracers.sample(_design, _sims, snap.nodes, snap.edges, _level.get("endpoints", []), _tracer_rng)` and store the three returned values into the snapshot fields.
- Do not remove or change `_p99()` yet — T2 does that. `snap.p99` keeps its current value this task.

## Verify
Append to `tests/sim/test_tracers.gd` (reuse the `_two_apps` design helper from T1's tests; `LEVEL` and seed style as `tests/sim/test_simulator.gd:1-32`):
1. `test_sim_samples_200_tracers`: `var s := Simulator.new(d, LEVEL, 12345).step()`; `s.tracer_totals.size() == 200`; `s.tracer_visits["client"] == 200`; visits of `app0` and `app1` sum to 200 and each is in `[75, 125]` (LB splits evenly).
2. `test_tracer_stream_deterministic`: same seed, step 3 ticks twice → identical `tracer_totals` each tick; seed 99 vs 100 → tick-0 totals differ.
3. `test_tracers_do_not_move_other_numbers`: with seed 12345 the tick-0 node metrics are unchanged — copy the assertions of `test_snapshot_has_all_metrics` (`tests/sim/test_simulator.gd:70-90`) for `wait`/`backlog`/`edges` into the new test at tick 0; they must still hold with tracers running (proves the tracer RNG didn't perturb Traffic).
`factory test tests/sim/test_tracers.gd` must pass, then the full gate.

## Constraints
- Expected size: ~45 changed lines across 3 files (+ the test file). Stop and report if much bigger.
- `sim/` stays pure; static types everywhere; the only randomness is the seeded `_tracer_rng`.
- Don't touch: `game/`, `sim/snapshot.gd`'s existing fields or `to_dict()` output, the `_p99()` function itself, slice/economy code.

## Out of scope
- Percentiles and removing the `_p99` approximation (T2). Per-endpoint aggregation (T3). Using tracers for on-screen dots, tracer timeout classification, and adding tracer data to `to_dict()` — none of that here.
