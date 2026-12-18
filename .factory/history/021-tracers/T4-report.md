Status: done
Gate: PASS (lint, test)
## Changed
- `sim/snapshot.gd`: added `tracer_totals`, `tracer_endpoints`, `tracer_visits` fields with a short comment; intentionally not in `to_dict()` (win checks don't need them).
- `sim/simulator.gd`: added `_tracer_rng`; `_init` seeds it `rng_seed ^ 0x54524143` (own stream); `step()` calls `Tracers.sample(_design, _sims, snap.nodes, snap.edges, _level.get("endpoints", []), _tracer_rng)` right after `_backward_pass(snap)` and stores the three returned values on the snapshot. `_p99()` untouched — `snap.p99` keeps its current value.
- `sim/tracers.gd` (beyond packet, forced by the gate): the first gate run failed `tests/sim/test_perf.gd` (item 010 AC1, tick < 1 ms — mean tick was 1986 us). Refactored `sample()` to build per-tick branch tables (destinations + cumulative weights, base latency, mean wait) once instead of per tracer per hop; `_walk` now scans the tables. RNG draw order (endpoint → wait → branch) and selection logic are byte-identical in distribution, so T1's seeded tests and replay determinism hold.
## Tests
- `test_sim_samples_200_tracers` in `tests/sim/test_tracers.gd`: step() produces 200 tracer totals/endpoints, client visited 200×, app0+app1 visits sum to 200 with each in [75, 125] (LB flow split). Proves AC1.
- `test_tracer_stream_deterministic` in `tests/sim/test_tracers.gd`: same seed → identical `tracer_totals` for 3 ticks across two runs; seeds 99 vs 100 → tick-0 totals differ.
- `test_tracers_do_not_move_other_numbers` in `tests/sim/test_tracers.gd`: seed-12345 tick-0 waits/latency/backlogs/edge rates equal `test_snapshot_has_all_metrics`' values — tracer draws on the separate stream don't perturb Traffic.
## Follow-ups
- The tracers.gd table-building refactor is a T1 file change the packet didn't anticipate; needed because the perf guard is a gate check and sampling 200 tracers/tick with per-hop string formatting doubled tick time. Behavior (values, draw order) unchanged; T1 tests pass as written.
- Slice tick time is back under the 1000 us budget but with less headroom than before; if tracers grow (timeouts, T2/T3) the budget may need an owner decision.
- Packet named the design helper `_two_apps` (test_simulator.gd); T1's test file spells the same graph `_design()` — reused that.
