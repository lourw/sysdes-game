Verdict: PASS

## AC check
- AC1: ✅ test_apply_rewire_lands + test_apply_is_atomic (tests/sim/test_config_changes.gd). Rewire proves edges+pattern land on the live design and the *next* step() routes traffic app→cache→db (cache>db > 0). Atomic proves a refused set ("Cycle" from _config_change_reason on a copy, sim/simulator.gd:253-255) leaves edges and CacheSim.pattern untouched. Both tests are falsifiable: dropping any apply step flips a specific assertion (snap.edges keys are only built from live design downstreams, sim/simulator.gd:369/389; pattern defaults to "cache-aside" at construction).

## Findings
- [nit] tests/sim/test_config_changes.gd:47-51: builder deviated from the packet's atomic change set — correctly. The packet's set (remove app>db, add db>client) produces no cycle under T1's removals-before-additions semantics, so it would have returned "" not "Cycle"; the substituted set (add db>app) genuinely closes app→db→app. Deviation is documented in the test comment; worth surfacing upstream so T3's packet doesn't reuse the packet-2 example as a refusal case.

## Notes
- factory test tests/sim/test_config_changes.gd: PASS. factory gate --item 29 --task 2: PASS (lint, test).
- Checked: add_node always seeds "config": {} (sim/design.gd:14) so the merge is safe; no new class_name; sim/ purity and static types hold; no debug leftovers; diff within budget (~21 + 64 test lines).
