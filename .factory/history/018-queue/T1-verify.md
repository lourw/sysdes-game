Verdict: PASS

## AC check
- AC1: ✅ `test_queue_acks_buffers_and_limits_emit` (tests/sim/test_queue.gd:18).
  Hand-recomputed against NodeModel.step: step(25000) → throughput
  min(25000,20000)=20000, backlog 25000-20000=5000, dropped 0;
  step(0) → drained 5000, backlog 0. Exactly the packet's numbers.
  Would fail if mu/emit-cap/backlog broke (e.g. wrong mu → tp ≠ 20000).
  The 2 ms ack is asserted via base_latency == 0.002 in
  test_queue_registry_defaults — same pattern other components use.
- AC2: ✅ `test_queue_full_drops` (tests/sim/test_queue.gd:32).
  step(20150): raw=150 → backlog clamps to 100, overflow 50 drops;
  step(21000): raw=100+1000 → backlog stays 100, dropped 1000.
  Deviation from packet's literal step(250): at the packet's own
  mu=20000, 250<capacity can never fill a backlog or drop (raw<0), so
  the literal input contradicts the packet's own expected outputs. The
  builder kept the expected pairs (100/50, 100/1000) exactly and fixed
  the input, with the reasoning commented at test_queue.gd:33-36.
  Test fails if drops break: with unbounded max_queue, backlog=150 and
  dropped=0. Not tautological.

## Evidence
- `factory test tests/sim/test_queue.gd` → PASS (fresh).
- `factory gate --item 18 --task 1` → PASS lint, PASS test.
- Router change safe: PRIORITY/ACCEPTS consumed only in sim/router.gd;
  "job" tests at test_simulator.gd:243 and test_router.gd:92 use
  replica-only downs, unaffected. No level data mentions "queue".
- Purity/scope: queue.gd is RefCounted-only, no rand*/game refs;
  level_validator untouched (uses its own COMPONENTS list, so "queue"
  stays out of palettes — matches out-of-scope). ~78 lines across 6
  files, within budget; both .uid files are Godot-generated. No debug
  code left.

## Findings (FAIL only if at least one is blocking)
- [nit] `sim/components/queue.gd:17`: unused param `node` in `_mu`
  (Godot UNUSED_PARAMETER warning); codebase convention is `_node`
  (lb_sim.gd:13). Packet spec literally wrote `_mu(node)`, so as-built.
- [nit] `tests/sim/test_queue.gd:38`: consider flagging the corrected
  AC2 inputs (20150/21000 vs packet's 250/1000) in the task notes so
  the packet author isn't surprised; the in-test comment covers it.
