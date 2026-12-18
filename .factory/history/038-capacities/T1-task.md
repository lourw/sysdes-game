## Goal
Add real-world throughput capacities and latencies for the Cache (ElastiCache Redis) and DB Primary (RDS) to `data/calibration.json`, each with the source URL you actually read and today's date (AC1). Numbers only — no sim or docs changes.

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:41-57`: the Capacity & latency method table (what source types are acceptable per quantity) and the fun-wins rule.
- `data/calibration.json`: the file you extend — copy the shape of the existing `cache.S` entry exactly.
- `tests/test_calibration.gd:54-77`: the schema every entry must satisfy (value > 0 number, non-empty unit, `https://` source, `yyyy-mm-dd` retrieved).

## Do
Add exactly these 8 entries to the `entries` object (key names are fixed — later tasks read them):

| key | what the value is | `"unit"` |
|---|---|---|
| `cache.S.capacity` | GET ops/s on one `cache.t3.small` node | `ops/s` |
| `cache.M.capacity` | GET ops/s on one `cache.m6g.large` node | `ops/s` |
| `cache.L.capacity` | GET ops/s on one `cache.r6g.xlarge` node | `ops/s` |
| `db_primary.S.capacity` | sustainable simple-query units/s on `db.t3.medium` | `units/s` |
| `db_primary.M.capacity` | same on `db.m6g.large` | `units/s` |
| `db_primary.L.capacity` | same on `db.r6g.2xlarge` | `units/s` |
| `cache.latency` | typical in-AZ Redis round-trip latency | `ms` |
| `db_primary.latency` | typical single simple-query time on RDS | `ms` |

Each entry: `value`, `unit`, `aws` (instance type + what the number measures), `source`, `retrieved` (today, `YYYY-MM-DD`), plus `note` where the number is derived.

Research — open these in the browser and record the URL you actually used:
- Redis ops/s: `https://redis.io/benchmarks/` (results per AWS instance type), or an AWS ElastiCache Redis benchmark blog/docs page. If no source covers the exact node type, take the closest size in the same family and record the type you actually used in `aws` + `note`.
- RDS: instance network/storage limits from `https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_PIOPS.StorageTypes.html` (gp3 IOPS baseline) or the instance-type docs, converted to units/s with the documented assumption from docs/07:47 ("a simple read ≈ 1–2 IOPS"). Put the IOPS figure, the conversion and the read-vs-write caveat in `note`.
- Latencies: published AWS figures (docs/07:49: Redis sub-ms in-AZ, DB queries single-digit ms). Cite the page that states them (e.g. an ElastiCache latency doc/blog and an RDS performance doc/blog).

**Never write a number from memory.** If no source gives a row, record the closest sourced figure with a `note` saying so; if you have nothing with a URL, add `"unverified": true` and list the row in your final report.

## Verify
- `factory test tests/test_calibration.gd` passes (it schema-checks every entry in the file).
- Report a `key | value | unit | source` table of the 8 entries for the owner.

## Constraints
- Expected size: ~64 changed lines in `data/calibration.json` only. If much bigger, stop and report.
- Valid JSON (commas!), 4-space indent like the existing file.
- Don't touch: `sim/`, `game/`, `docs/`, tests.

## Out of scope
- App Server req/s and its assumption (T2). Provisioning times (T3).
- Changing `sim/` μ or latency values or docs/03 §9 — the placeholders stay until a later wiring item.
