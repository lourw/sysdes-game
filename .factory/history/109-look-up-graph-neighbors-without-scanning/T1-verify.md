Verdict: PASS

## AC check
- AC1: ✅ downstream/upstream (sim/design.gd:59-72) read `_down`/`_up` via `_ensure_neighbors()` guarded by `_cached_version == version` (sim/design.gd:136). Every mutator bumps version: add_node:20, remove_node:28, add_edge:47 (success only; refused cycle pops the edge, no bump), remove_edge:55 (only when found), clear():78, from_dict:124-125 (direct appends covered). topo_order() scans edges directly (sim/design.gd:83-84), so add_edge's mid-edit call never reads a stale cache. Proven by `test_neighbors_follow_every_edit` (add_edge, remove_edge, remove_node, clear, from_dict, unknown ids) and `test_refused_cycle_leaves_neighbors_alone`; focused test PASS, full gate PASS (lint+test).

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/design.gd:143-156`: the packet's "keeping edge order and no duplicates" is only exercised at Design level by single-neighbor chains; no new test asserts a node with 2+ neighbors (the `down_list.append` branch). Scenario: a copy-semantics regression in `var down_list: Array[String] = _down[from_id]` would silently drop all but the first neighbor; currently caught only indirectly by sim tests on fan-out graphs (big-bang, failover), which pass. Fix: add one assert like `downstream("lb") == ["app1","app2"]` after two add_edge calls.

Verified separately: all four production callers of downstream/upstream (main.gd:143, simulator.gd:505,672, tracers.gd:33) iterate the shared arrays read-only, so returning the cache without a copy is safe; the "callers must not modify" comments are present. No direct `edges` mutation outside Design outside from_dict/add_edge paths (design_store.gd:57 uses add_edge). No debug leftovers; scope matches packet.
