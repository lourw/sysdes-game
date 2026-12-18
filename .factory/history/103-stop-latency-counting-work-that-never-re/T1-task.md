## Goal
Absorbed requests add no downstream time in the backward pass.
## Read first (only these)
- `sim/simulator.gd` (`_backward_pass`): `wsum`, `w_resp`, `down_resp`
- `tests/sim/test_backward_pass.gd`: style
- `docs/03-simulation-model.md` section 3, "Latency flows backward"
## Do
- Compute `down_resp` as `w_resp / maxf(wsum, throughput)`, where `throughput` is the node's own, and 0.0 when both are 0. The App's edges carry DB units that can add up to more than its throughput, so `wsum` still wins there.
- Add one sentence to that doc section: absorbed requests count as zero downstream time.
## Verify
- Add `test_cdn_hits_skip_the_origin` in `tests/sim/test_backward_pass.gd`: client, cdn, App S, DB S in a chain at 100 req/s. The client's response time equals `cdn latency + 0.05 * app response_time` within 0.0001.
- Existing chain and weighted-average tests must stay green unchanged.
## Constraints
- Expected size: ~6 changed lines plus tests. Don't touch `sim/tracers.gd`.
