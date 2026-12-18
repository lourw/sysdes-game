Status: done
Gate: PASS (lint, test)
## Changed
- `sim/tracers.gd`: new `Tracers` (pure RefCounted) — `sample()` draws the tick's 200 tracer requests (docs/03 §6): sources split by largest-remainder on `nodes[id]["rate"]` (even split if total rate 0), each tracer draws an endpoint from normalized shares (-1 if none), then walks the graph adding `base_latency` + exponential wait (mean `nodes[id]["wait"]`) per node, branching proportionally to the `weights` flow split, +1ms per edge; stops at dead ends or zero-weight fan-outs. Returns `{"totals", "endpoints", "visits"}`. All randomness from the passed-in rng; draw order is tracer-index then downstream-order, so runs replay from the seed alone.
- `tests/sim/test_tracers.gd`: 4 GUT tests over client -> lb -> {app0, app1} -> db at 400 req/s.
## Tests
- `test_split_proportional_to_flow`: 200 totals; client/db visited 200×; the app split is 200 total and each app gets 75–125 of the tracers (seed 7) — proves AC1.
- `test_times_match_hand_math`: every total ≥ 0.034 s (0 + 0.001 + 0.02 + 0.01 base + 3 × 0.001 edges); mean in [0.115, 0.175] ≈ 0.034 + 0.1 mean wait.
- `test_deterministic`: seed 7 twice → identical totals; seed 8 differs.
- `test_endpoint_attribution`: shares 0.7/0.3 → counts 120–160 / 40–80; empty endpoints → every tag -1.
## Follow-ups
- Packet arithmetic slip: test 2's stated lower bound "0.044" doesn't match its own sum (0.001+0.02+0.01+3×0.001 = 0.034). Implemented the corrected 0.034 bound (with 1e-9 float slack); the packet's mean band [0.115, 0.175] is unchanged and passes.
- Sources with rate 0 among positive-rate sources get 0 tracers (largest-remainder handles it); packet didn't dictate this case explicitly.
- `.uid` files for both new scripts are generated and left untracked for the scheduler commit.
