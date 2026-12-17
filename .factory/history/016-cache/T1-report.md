Status: done
Gate: PASS (lint, test)
## Changed
- `sim/components/cache_sim.gd`: new CacheSim — warmth (starts 0), hit rate = cached bucket mass x warmth, `warm(in_rate)` fills from misses (capped at 1.0, no-op while crashed), `crash()` resets warmth (thundering herd), size tables (mu 50k all sizes, 1 ms, $40/80/160, holds 2/4/8 buckets), `pattern` from node config (default cache-aside), `is_sink()` true. + `cache_sim.gd.uid`.
- `sim/components/registry.gd`: registered `"cache": preload(...cache_sim.gd)` in TYPES.
- `sim/router.gd`: `ACCEPTS` gains `"cache": ["read"]`; PRIORITY untouched.
- `docs/03-simulation-model.md`: after the §9 table, one line recording the cache warming placeholder (fill_rate 0.001 per missed req/s, level key `cache_fill_rate`).
- `tests/sim/test_router.gd`: `test_accepts_unknown_type_is_false` used `"cache"` as its unknown-type placeholder; registering the cache made that false. Swapped the placeholder to `"quantum"` (same intent, still asserts unknown types accept nothing). Required by the packet's registry change.
- `tests/sim/test_cache.gd`: new test file (+ its Godot-generated `.uid`).
## Tests
- `test_cache_tables_via_registry`: cache S from the registry has mu 50000, base latency 0.001, cost 40, is a sink (docs/03:332).
- `test_cached_mass_skew_1`: S mass = 1.5/H16, M mass = 2.083333/H16 — cached mass is the popularity of the held buckets (AC1).
- `test_cold_starts_and_warms`: warmth 0 -> hit rate 0, miss fraction 1; warm(100) at fill 0.001 -> warmth 0.1, hit rate 0.125*0.1; warm(100000) caps warmth at 1.0, hit rate = mass 0.125 (AC1).
- `test_crash_resets_warmth`: crash sets warmth 0 / hit rate 0 and warm() stays cold while crashed.
- `test_router_accepts_cache_reads`: Router accepts reads, rejects writes for cache.
- `factory test tests/sim/test_cache.gd`: PASS. `factory gate --item 16 --task 1`: PASS (lint + full test suite).
## Follow-ups
- `warm()` has no caller and `pattern` is unread until T2/T3 (simulator loop / read-through) — expected per packet.
- LevelValidator's palette list was not extended with "cache" (packet didn't ask; validator change belongs with whichever task puts caches in shipped levels).
