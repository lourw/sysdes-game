Status: done
Gate: PASS (lint, test)
## Changed
- `sim/simulator.gd`: `_backward_pass` now computes `down_resp` as `w_resp / maxf(wsum, node throughput)` (0.0 when both are 0), so requests a node absorbs (CDN/cache hits) count as zero downstream time; App edges carry DB units so `wsum` still wins there.
- `tests/sim/test_backward_pass.gd`: added `test_cdn_hits_skip_the_origin`.
- `docs/03-simulation-model.md`: added one sentence to "Latency flows backward" — absorbed requests count as zero downstream time.
## Tests
- `test_cdn_hits_skip_the_origin` in `tests/sim/test_backward_pass.gd`: client→cdn→app S→db S at 100 req/s; proves the client's response time equals `cdn latency + 0.05 * app response_time` (±0.0001). Failed before the fix (0.0401 vs 0.0115 — the 95% edge hits were paying full origin time), passes after.
- Existing `test_chain_response_times_add_up`, `test_weighted_average_of_downstreams`, and the full suite stayed green unchanged (gate PASS).
## Follow-ups
- none
