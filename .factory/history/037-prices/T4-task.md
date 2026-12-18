## Goal
Record us-east-1 on-demand RDS (PostgreSQL) prices into `data/calibration.json`: the three Primary sizes, storage, and the Standby / Read Replica pricing rules (AC1).

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:13-35`: mapping rows (DB Primary S/M/L, Standby "roughly 2x", Read Replica "same as the instance size", plus storage GB) and the pricing method.
- `data/calibration.json`: the file you are extending; match the entry shape T2 added.
- `tests/test_calibration.gd`: the schema test your entries must satisfy.

## Do
Add exactly these 6 entries to `entries`:

| key | AWS basis (`"aws"`) | `"unit"` |
|---|---|---|
| `db_primary.S` | RDS PostgreSQL Single-AZ `db.t3.medium` | `USD/hour` |
| `db_primary.M` | RDS PostgreSQL Single-AZ `db.m6g.large` | `USD/hour` |
| `db_primary.L` | RDS PostgreSQL Single-AZ `db.r6g.2xlarge` | `USD/hour` |
| `db_primary.storage` | RDS gp3 storage | `USD/GB-month` |
| `db_standby` | RDS Multi-AZ deployment of `db.m6g.large` | `multiplier of db_primary price` |
| `read_replica` | RDS read replica billing | `multiplier of db_primary price` |

- Instance sizes: keep the table's suggestion; if a type is not on the price page use the closest size in the same family and record what you used in `aws`.
- `db_standby` and `read_replica` are **multipliers**: open the pricing page, find the Multi-AZ price for the same instance and divide by its Single-AZ price; record that ratio (1 decimal) as `value` and say which two prices you divided in a `"note"` field. The docs expect roughly 2.0 — if the page shows the replica billed at the same Single-AZ rate, `read_replica` value is `1.0` with a note. Do not hardcode 2.0 or 1.0 without checking the page.
- Exact prices, not rounded (docs/07:34). `source` = the URL you actually read; `retrieved` = today.
- Source: `https://aws.amazon.com/rds/postgresql/pricing/` (region US East N. Virginia; the Instance and Storage tabs/sections). **Never write a price from memory.** If a number can't be confirmed from an opened page, add `"unverified": true` and list that row in your final report.

## Verify
- `factory test tests/test_calibration.gd` passes.
- Report a `key | value | unit | source` table of the 6 entries for the owner.

## Constraints
- Expected size: ~45 changed lines in `data/calibration.json` only. If much bigger, stop and report.
- Valid JSON, 4-space indent, keep entries in the table order above.
- Don't touch: `sim/`, `game/`, `docs/`, tests.

## Out of scope
- ElastiCache, SQS, CloudFront (T3). Provisioned IOPS or io2 storage — gp3 only.
