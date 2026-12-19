Status: done
Gate: PASS (lint, test)
## Changed
- `sim/request_mix.gd`: new `RequestMix` (RefCounted, statics only). `per_request(level)` returns float `read`/`write`/`job` per request: `Endpoints.expand_all(endpoints, 1.0)` divided by the sum of shares (unnormalized). Falls back to `{read: read_share (default 1.0), write: 1 - read_share, job: 0}` when there are no endpoints, the share sum is <= 0, or `expand_all` yields no class-mapped work. `.uid` generated.
- `tests/sim/test_request_mix.gd`: new test file (5 tests), `.uid` generated.
## Tests
- `test_per_request_endpoint_mix` in `tests/sim/test_request_mix.gd`: shares 0.9 (3 reads) / 0.1 (1 write + enqueue) give read 2.7, write 0.1, job 0.1. Failed before the helper existed, passes after.
- `test_per_request_unnormalized_shares`: shares 1.8 / 0.2 give the same averages (division by share sum).
- `test_fallback_without_endpoints`: AC2 — no endpoints, read_share 0.9 gives 0.9 / 0.1 / 0; empty level gives 1.0 / 0.0 / 0.0.
- `test_fallback_endpoints_without_work`: endpoints present with empty `work` fall back the same way.
- `test_fallback_zero_share_sum`: share sum 0 falls back instead of dividing by zero.
## Follow-ups
- Endpoints that list only `static` (or unknown) ops do NOT trigger the fallback — their read/write/job average is honestly 0 (the fallback is only for "no data", not for "no read/write/job work"). If item 104's integration wants static-only levels to fall back too, that is a one-line change in `per_request`.
- `per_request` returns exactly the three keys; `static` fan-out is intentionally not exposed here (packet scope).
