Verdict: PASS

## AC check
- AC1: ✅ `test_reads_prefer_replica_writes_to_db` (app>replica 180 = 200×0.9, app>db 60 = 200×3×0.1, errors 0), `test_reads_split_evenly_across_replicas` (90/90/60), `test_crashed_replica_gets_no_reads` (crashed edge exactly 0.0, healthy takes all 180, writes still 60). All hardcoded expectations; an even-split regression yields 120/120 and fails. `test_weighted_average_of_downstreams` re-pinned to 90/270 with traffic weights (90·r_db + 270·r_rep)/360 — Sakasegawa wait is strictly increasing in ρ (node_model.gd:53-54) and db/rep are both M at loads 90 vs 270, so r_db ≠ r_rep and the weighting assertion is not vacuous.

## Evidence
- `factory test` on test_replica.gd (3/3, 11 asserts, verified in GUT log), test_backward_pass.gd, test_cache.gd: all PASS. `factory gate --item 17 --task 2`: PASS lint, PASS test.
- Guard verified against packet: no replicas → {} → old path (app→db, cache-aside byte-identical; cache tests pass). All-crashed → {} → old path (T3 left alone). Read-through cache is a non-sink (cache_sim.gd:68-69) so the `elif not is_sink()` bail keeps read-through mixes on today's path; ReplicaSim extends DbSim (sink), so checking non-replica backs is equivalent to "every back is a sink".
- Simulator uses shares verbatim for present downs and applies edge_multiplier only to absent ones (simulator.gd:121-124); shares here embed the amp (0.9 + 0.3), so total sink load = 240 = 200×1.2 as claimed.
- Constraints held: router.gd / simulator.gd / replica_sim.gd / cache tests untouched; sim/ purity and static types fine; no debug code; diff is the packet's 3 files + auto-generated .uid.

## Findings
- [nit] `sim/components/app_sim.gd:60-61`: docstring asserts "the sink total is the amp", but with app wired to replicas and no primary (primaries == 0, line 91 skips all writes) the edge total is only read_units (0.9×throughput), not amp. Reachable design (design.gd only limits db primaries); the write class is still surfaced by the untouched class-level `Router.unroutable`, and the packet declares this out of scope, so behavior is as specified — only the comment overpromises. Scenario: app→replica only, edges sum to 180 not 240. Fix: qualify the sentence ("when a primary is wired") or note the no-DB case in T3.
