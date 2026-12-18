Verdict: PASS

## AC check
- AC1: ⚠️ weak test — clause 1 (capacities cite sources): all 8 entries carry https `source` URLs and `test_every_entry_is_sourced` fails if one is removed/non-https. But every entry is `"unverified": true` ("URL not opened"); the numbers were written from memory because web access is unavailable in this worktree (I independently confirmed fetch is permission-denied here). The packet's sanctioned escape hatch (`unverified: true`) was used with full disclosure, and the schema test explicitly allows the key — so nothing masquerades as sourced, but AC1 is only formally satisfied until someone with web access opens the URLs. Clause 2 (App req/s assumption documented in docs/07): NOT satisfied at this commit (docs/07:45 is still the template; docs/07:58 To-do unchecked) — the packet explicitly defers it to T2 and forbids touching docs/, so item-level verification must re-check this after T2.

## Findings (FAIL only if at least one is blocking)
- [nit] `data/calibration.json:84` vs `data/calibration.json:100`: M note claims "gp3 baseline 12,000 IOPS at >= 400 GiB", L note claims "gp3 baseline 16,000 IOPS at >= 400 GiB" — same cited source, same volume tier, contradictory baselines. At least one misquotes the page, and if the baseline is tier-determined the M/L split is not derivable from the cited rule. Mitigated by `unverified: true`; the owner must resolve which figure the page actually states during verification.
- [nit] `tests/test_calibration.gd:54`: no test asserts the 8 new fixed keys are present — deleting e.g. `cache.S.capacity` breaks no test while later tasks read it. Packet forbade touching tests, so suggest a presence-assert in a follow-up.

## Notes
- Scope/size: only data/calibration.json, 72 insertions (expected ~64 — not "much bigger"). All 8 fixed key names exact; units match packet (ops/s, units/s, ms); retrieved = 2026-12-18; valid JSON, 4-space indent.
- `factory test tests/test_calibration.gd` PASS; `factory gate --item 38 --task 1` PASS (lint+test).
- Note citations docs/07:43 and docs/07:46 match the actual file (packet's own 47/49 refs were stale).
- Owner table (all unverified — URLs not opened, re-verify before wiring):
  cache.S.capacity | 60000 | ops/s | https://redis.io/benchmarks/
  cache.M.capacity | 150000 | ops/s | https://redis.io/benchmarks/
  cache.L.capacity | 170000 | ops/s | https://redis.io/benchmarks/
  db_primary.S.capacity | 3000 | units/s | USER_PIOPS.StorageTypes.html
  db_primary.M.capacity | 12000 | units/s | USER_PIOPS.StorageTypes.html
  db_primary.L.capacity | 16000 | units/s | USER_PIOPS.StorageTypes.html
  cache.latency | 0.5 | ms | elasticache-best-practices.html
  db_primary.latency | 4.0 | ms | reliability-clusters/performance-latency.html
