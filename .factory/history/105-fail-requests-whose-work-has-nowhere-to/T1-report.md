Status: done
Gate: PASS (lint, test)
## Changed
- `sim/request_mix.gd`: added `needing(level, classes) -> float` — share of requests whose endpoint uses any of `classes` (endpoint shares over the share sum, a request counted once); fallback without usable endpoints is the legacy split (read_share for "read", 1 - read_share for "write", nothing for "job"), capped at 1.
- `sim/components/component_sim.gd`: added `unserved_fraction(downs, sims) -> float` returning 0.0 (only the App routes per class).
- `sim/components/app_sim.gd`: kept `_level`; overrode `unserved_fraction` — reads need a cache-aside cache, replica or DB; writes a DB; jobs a queue or worker; returns 0.0 when the App uses its `{}` even split (read-through cache or other relay downstream).
- `sim/simulator.gd`: in `step()`, when `downs` is non-empty, `throughput * unserved_fraction` is added to run `errors` and stored as `res["unserved"]`; `_backward_pass` adds `unserved` to `own_errors`. The no-wires (`downs.is_empty()`) path is untouched.
## Tests
- `test_writes_without_a_db_are_errors` in `tests/sim/test_backward_pass.gd`: client + App S + one replica at 100 req/s, read_share 0.9 — the 10% writes with nowhere to go give App, client and run error rate 0.1. Failed before the fix (0.0), passes after.
- `test_jobs_without_a_queue_are_errors` in `tests/sim/test_backward_pass.gd`: endpoints 0.9 read / 0.1 write+enqueue, App + DB M — the 10% jobs with no queue or worker give App and run error rate 0.1. Failed before, passes after.
- `test_needing_endpoint_share` and `test_needing_fallback_without_endpoints` in `tests/sim/test_request_mix.gd`: hand-computed `needing` values (0.9/0.1/0, class-pair counted once, unnormalized shares, zero-share-sum fallback).
- No existing test needed a DB added; the full suite passed unchanged.
## Follow-ups
- None. docs/03 §3 line 119 already specifies this behavior, so no doc change was needed.
