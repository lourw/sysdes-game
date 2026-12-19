Status: done
Gate: PASS (lint, test)
## Changed
- `sim/cause_chain.gd`: added static `explain(snapshots, level, design) -> Dictionary` — reuses T1's `first_failing_window` (returns `{}` when empty), prefers crash as root when the root was unhealthy at or before the breach tick (`_crashed_before`), walks the design edges downstream from the root (`_path` + `_next_node`: highest edge rate in the breach snapshot under `"%s>%s"`, ties to first in edge order, cycle-guarded), emits steps `{"node", "tick", "kind", "value"}` — root `crash` (0.0) or `saturation` (rho), per-node `backlog` (>0) else `response` (response_time), final `p99` step with `node ""` — and returns `{root, tick, steps}`. Added `_nodes(snap)` helper accepting Snapshot objects or dicts. T1's functions untouched.
- `tests/sim/test_cause_chain.gd`: extended with `client -> app -> db` design fixture and three packet tests (plus path-direction assertion).
## Tests
- `test_saturated_db_chain` in `tests/sim/test_cause_chain.gd`: AC1 — root "db", first step `{"node":"db","tick":12,"kind":"saturation","value":1.4}`, last step `{"node":"","tick":12,"kind":"p99","value":0.160}`, >= 2 steps.
- `test_crash_is_root_when_it_precedes`: AC2 — db unhealthy ticks 8..12 -> first step is `crash` on "db", chain still ends at p99.
- `test_explain_no_failure_returns_empty`: clean 15-tick run -> `{}`.
## Follow-ups
- Root `""` (no qualifying node, T1 edge case): the packet didn't dictate behavior; I emit only the final p99 step (no fake root step). Confirm with the owner if the UI needs something else.
- Diff is 144 insertions vs the packet's ~70 estimate — mostly the path/crash helpers and fixture; scope unchanged (2 files, nothing out of packet).
- Multiple outgoing edges tie-breaking is implemented (highest rate, then edge order) but not exercised by a fixture with two live edges; packet specified only the three tests.
