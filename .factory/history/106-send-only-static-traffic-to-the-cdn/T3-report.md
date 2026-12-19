Status: done
Gate: PASS (lint, test)
## Changed
- `sim/request_mix.gd`: `per_request` and `needing` now leave out static-only endpoints and divide by the remaining shares, so both describe API requests; with only static endpoints all counts (and `needing`) are 0. Added private `_api_endpoints` / `_is_static_only` helpers and reused them in `static_share` (behavior unchanged).
- `sim/components/app_sim.gd`: `outbound_shares` multiplies every class share (cache/store reads, writes, jobs) by `1.0 - static_fraction`, and `unserved_fraction` multiplies `RequestMix.needing` by the same factor — static requests that reach the App use its capacity but cause no reads, writes or jobs.
- `tests/sim/test_app_static.gd`: added `test_static_requests_cause_no_db_work`.
## Tests
- `test_static_requests_cause_no_db_work` in `tests/sim/test_app_static.gd`: T2's first-test graph and level (client→cdn, client→app, cdn→app, app→db; 100 req/s, 25% static). Asserts the App receives 76.25 (75 api + 1.25 misses) yet `app>db` is exactly 75, and without the CDN the App receives 100 and `app>db` is still 75. Written first; failed 57.1875 (= 76.25 × 0.75) before the fix, passes after.
- Full gate (`factory gate --item 106 --task 3`): lint PASS, all tests PASS.
## Follow-ups
- None. Docs already mandate this (docs/03 §2 static row, §3 rule 5, §5 App/CDN rows: static is App-served work, never DB work); no doc change needed.
