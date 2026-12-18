## Goal
Record us-east-1 on-demand prices for ElastiCache (Redis), SQS and CloudFront into `data/calibration.json` (AC1); then add the completeness test proving every MVP mapping row now has a priced entry, and confirm the docs table.

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:11-35`: mapping rows and pricing method.
- `data/calibration.json`: extends the entries T2 and T4 added — match their shape exactly.
- `tests/test_calibration.gd`: existing schema test; you add a third test here.

## Do
1. Add exactly these 6 entries to `entries`:

| key | AWS basis (`"aws"`) | `"unit"` |
|---|---|---|
| `cache.S` | ElastiCache Redis `cache.t3.small` | `USD/hour` |
| `cache.M` | ElastiCache Redis `cache.m6g.large` | `USD/hour` |
| `cache.L` | ElastiCache Redis `cache.r6g.xlarge` | `USD/hour` |
| `queue.requests` | SQS request pricing | `USD/million requests` |
| `cdn.transfer` | CloudFront data transfer out | `USD/GB` |
| `cdn.requests` | CloudFront requests | `USD/10k requests` |

   Sources — open in the browser, record the URL actually used, `retrieved` = today:
   - ElastiCache: `https://aws.amazon.com/elasticache/pricing/` (Redis, us-east-1).
   - SQS: `https://aws.amazon.com/sqs/pricing/` (standard queue tier, us-east-1).
   - CloudFront: `https://aws.amazon.com/cloudfront/pricing/` (US/Europe tier for transfer; note in `"note"` that free-tier tiers don't change the list price).
   - If a cache size doesn't exist on the page, use the closest size in the same family and record it in `aws`. Exact prices, not rounded (docs/07:34). **Never write a price from memory**; if you can't confirm a number from an opened page, add `"unverified": true` and list that row in your final report.

2. In `tests/test_calibration.gd` add `test_every_mvp_row_priced`: assert `entries` has every key of this list — `app_server.S`, `app_server.M`, `app_server.L`, `worker.S`, `worker.M`, `worker.L`, `load_balancer.base`, `db_primary.S`, `db_primary.M`, `db_primary.L`, `db_primary.storage`, `db_standby`, `read_replica`, `cache.S`, `cache.M`, `cache.L`, `queue.requests`, `cdn.transfer`, `cdn.requests` — one assert per key with the key in the message. This is the AC1 guard.

3. In `docs/07-aws-calibration.md`, replace the "e.g. ..." contents of the *Sizes map to (to confirm)* column for the rows you and T2/T4 recorded (App Server, Load Balancer, Cache, DB Primary, DB Standby, Read Replica, Queue, Worker, CDN) with the confirmed instance ids / pricing basis, dropping "e.g." and "(to confirm)" from the header. Leave the non-MVP rows (Object Storage, WAF, Autoscaling, Monitoring) untouched.

## Verify
- `factory test tests/test_calibration.gd` passes (all three tests), then the full gate.
- Report a `key | value | unit | source` table of your 6 entries, plus the count of entries now in the file (expect 19), for the owner.

## Constraints
- Expected size: ~75 changed lines across 3 files. If much bigger, stop and report.
- Valid JSON, 4-space indent. Don't modify entries added by T2/T4.

## Out of scope
- S3, WAF, CloudWatch, Auto Scaling prices (not MVP per docs/05-mvp-scope.md:14). CloudFront request tiers beyond the standard one. Checking the docs/07 "To do" boxes — the owner does that after spot-checking.
