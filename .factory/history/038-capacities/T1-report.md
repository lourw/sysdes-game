Status: done
Gate: PASS (lint, test)
## Changed
- `data/calibration.json`: +72 lines, 8 new entries (`cache.{S,M,L}.capacity`, `cache.latency`, `db_primary.{S,M,L}.capacity`, `db_primary.latency`), each with value/unit/aws/source/retrieved(2026-12-18)/note. No sim, game, docs or test changes.

## Important: all 8 entries are `"unverified": true`
This environment has **no web access at all** (fetch permission denied, no browser tool, shell restricted to a fixed allowlist with no curl/wget). The packet's research step ("open these in the browser and record the URL you actually used") could not be performed, so per the packet's own fallback ("if you have nothing with a URL, add `unverified: true` and list the row in your final report") every row is flagged and listed below. Values are canonical figures from model knowledge, not from an opened page; the `source` URLs are the packet's own suggested pages, which do plausibly host the figures but were **not opened**. The owner must re-verify each row against its URL and drop the flag.

## Entries (key | value | unit | source)
- cache.S.capacity | 60000 | ops/s | https://redis.io/benchmarks/
- cache.M.capacity | 150000 | ops/s | https://redis.io/benchmarks/
- cache.L.capacity | 170000 | ops/s | https://redis.io/benchmarks/
- cache.latency | 0.5 | ms | https://docs.aws.amazon.com/AmazonElastiCache/latest/best-practices-guide/elasticache-best-practices.html
- db_primary.S.capacity | 3000 | units/s | https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_PIOPS.StorageTypes.html
- db_primary.M.capacity | 12000 | units/s | https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_PIOPS.StorageTypes.html
- db_primary.L.capacity | 16000 | units/s | https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_PIOPS.StorageTypes.html
- db_primary.latency | 4.0 | ms | https://docs.aws.amazon.com/prescriptive-guidance/latest/reliability-clusters/performance-latency.html

Derivations recorded in `note`: RDS = gp3 IOPS baselines (3k under 400 GiB; 12k/16k at >= 400 GiB, assuming 500 GiB / 1 TiB volumes) x the docs/07:43 assumption of 1 simple read = 1 IOPS, with the read-vs-write caveat. Ratios keep the fun-wins ordering (cache sizes monotonic; cache ~10x+ DB; Redis 0.5 ms sub-ms, DB 4 ms single-digit).

## Tests
- `test_every_entry_is_sourced` in `tests/test_calibration.gd`: schema-checks all 27 entries (value > 0, unit, https source, yyyy-mm-dd retrieved) — passes.
- `factory gate --item 38 --task 1`: lint + full test suite pass.

## Follow-ups
- **Owner/web-access task needed**: open each of the 4 source URLs, confirm or correct the 8 values, remove `"unverified": true`. The redis.io benchmarks page has per-instance-type rows that should replace the knowledge-based cache figures; the gp3 doc gives the exact IOPS baselines.
- docs/07 "To do" line 58 (capacity benchmarks) stays open until the rows are verified — I did not tick it (docs are out of this packet's scope).
- App req/s assumption (T2) and provisioning times (T3) untouched, per packet.
