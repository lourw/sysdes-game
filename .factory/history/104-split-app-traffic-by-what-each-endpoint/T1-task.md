## Goal
A pure helper that says how many reads, writes and jobs an average request does.
## Read first (only these)
- `sim/endpoints.gd`: `expand_all(endpoints, total)`; shares are not normalized
- `docs/03-simulation-model.md` section 2, "Endpoints" and "Request classes"
- `tests/sim/test_endpoints.gd`: style
## Do
- Create `sim/request_mix.gd`: `class_name RequestMix extends RefCounted` with `static func per_request(level: Dictionary) -> Dictionary`, returning float counts for `read`, `write` and `job`.
- With endpoints: `Endpoints.expand_all(endpoints, 1.0)` divided by the sum of shares.
- When there are no endpoints, the shares sum to 0, or no endpoint lists any work: `read` is `read_share` (default 1.0), `write` is `1 - read_share`, `job` is 0.
## Verify
- New `tests/sim/test_request_mix.gd`: shares 0.9 (read x3) and 0.1 (write x1, enqueue) give read 2.7, write 0.1, job 0.1; shares 1.8 and 0.2 give the same; no endpoints with read share 0.9 gives 0.9, 0.1, 0; endpoints without work fall back the same way.
## Constraints
- Expected size: ~35 lines plus tests. Commit the `.uid` files. Don't touch other sim files.
