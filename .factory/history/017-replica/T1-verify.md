Verdict: PASS

## AC check
- AC2: ✅ (T1 slice) `test_replica_crash_zeroes_capacity` proves crash behaves like any server pool: `crash()` zeroes `model.servers`, and `NodeModel.step`'s capacity-0 branch (node_model.gd:23-32) turns all inbound load into drops (dropped==100.0, throughput==0.0) — the same mechanism as `CacheSim.crash()`'s read-through path (cache_sim.gd:59-63). Healthy-before assertion (dropped==0.0) rules out a tautology: the test fails if `crash()` stops zeroing servers. `test_db_component_via_registry` proves registry wiring via `assert_true(replica is ReplicaSim, ...)`, so it fails if registry.gd still points at db_sim. The "reads return to the primary when all replicas are down" half of AC2 is explicitly deferred to T3 by the packet (routing is T2/T3); no T1 test could cover it.

## Evidence
- `factory test tests/sim/test_components.gd`: PASS.
- `factory gate --item 17 --task 1`: lint PASS, test PASS.
- Doc-comment claims verified against sources: docs/03 §9 line 334 "Read Replica | same as DB size" ✓; §5 line 227 "Same as DB, but reads only" ✓; `Router.ACCEPTS["replica"] == ["read"]` (router.gd:24) backs the read-only claim ✓.
- Purity/typing: ReplicaSim extends DbSim → ComponentSim → RefCounted; no Node/SceneTree; `var crashed: bool`, `-> void` statically typed. lint passes.
- `replica_sim.gd.uid` committed, matching the per-component .uid convention (git ls-tree sim/components/).
- Scope: 35 insertions / 4 deletions across 4 files + generated .uid; packet said ~25 across 4 + uid. The 16 test lines were prescribed by the packet. No changes to the forbidden files (app_sim.gd, router.gd, simulator.gd). No leftover debug code.

## Findings
- None blocking. No nits worth recording: the `crashed` flag being read only by tests today is per the packet ("only called by tests for now, same as CacheSim.crash()").
