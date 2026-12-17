Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/cache_sim.gd`: read-through pattern is no longer a sink — `is_sink()` returns `pattern != "read-through"`; `forward_classes()` returns `["read"]` for a read-through cache (so no downstream = unroutable); `outbound_shares()` gives each downstream `miss_fraction() / downs.size()` (hits absorbed since shares sum below 1.0; warmth read at tick start). Cache-aside behavior untouched; no simulator/App/registry changes.
- `tests/sim/test_cache.gd`: added `THROUGH_LEVEL` fixture, `_through_design()` and two tick-loop tests (inserted before the cache-aside fallback test to keep grouping).
## Tests
- `test_read_through_forwards_misses` in `tests/sim/test_cache.gd`: cold cache forwards all 240 req/s app>cache and cache>db, warmth caps at 1.0, db rho = 240/1200, no errors; warm tick 2 forwards 240*0.875 = 210 to the DB (hits absorbed) while app>cache stays 240.
- `test_read_through_without_downstream_is_unroutable` in `tests/sim/test_cache.gd`: read-through cache with no downstream reports `unroutable == ["read"]` and error_rate 1.0 (240 of 240).
## Follow-ups
- Crashed read-through cache failing reads is T4 (out of scope here); `crash()` unchanged and cache-aside tests still pass.
- Docs needed no change: docs/03 §3 line 112 already documents read-through forwarding, and behavior matches it.
