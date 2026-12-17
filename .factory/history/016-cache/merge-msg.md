Add CacheSim (docs/03 Cache row, §9): warmth starts cold and rises with
misses; hit rate = popularity mass of the held buckets x warmth; a crash
resets warmth (thundering herd). Two wiring patterns behave differently:
cache-aside splits App reads to the cache and sends misses (plus writes)
straight to the DB, bypassing a dead cache; read-through forwards the
miss fraction from the cache itself, so a crashed cache fails reads.

Routing gains per-edge outbound_shares (default even split preserved);
warmth is read at tick start for determinism. Fill rate is a placeholder
(level key cache_fill_rate), documented in docs/03.
