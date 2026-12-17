Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/cache_sim.gd`: `crash()` now also zeroes `model.servers` when `pattern == "read-through"`, reusing NodeModel's zero-capacity branch (dropped = rate, throughput = 0) so a crashed read-through cache turns its inbound reads into errors and forwards nothing to its DB. Cache-aside keeps its servers and still absorbs (T2 fallback untouched). Also refreshed the file's stale header comment (read-through forwarding shipped in T3).
- `tests/sim/test_cache.gd`: appended `test_read_through_crash_fails_reads` and `test_cache_aside_crash_still_error_free`.
## Tests
- `test_read_through_crash_fails_reads` in `tests/sim/test_cache.gd`: after a mid-run crash, `edges["cache>db"] == 0.0` (nothing forwarded), snapshot `error_rate == 1.0` (all 240 reads fail), `nodes["cache"]["error_rate"] == 1.0`, warmth reset to 0.0 and a direct `warm()` while crashed is a no-op. Failed before the change (240 forwarded, 0 errors), passes after.
- `test_cache_aside_crash_still_error_free` in `tests/sim/test_cache.gd`: guards the pattern condition — a crashed cache-aside cache still yields `error_rate == 0.0`.
- Full `factory gate` (make test + make lint): PASS.
## Follow-ups
- No restore/heal for the zeroed servers: recovery is scripted events, a later item per the packet.
- The stale header-comment touch-up was inside the packet's file but beyond the literal crash() line; no behavior change.
