## Goal
Record us-east-1 on-demand prices for EC2 (App Server, Worker) and the Application Load Balancer into `data/calibration.json` (AC1). The owner will spot-check the numbers, so every entry needs the URL you actually read it from and today's date.

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:11-35`: mapping rows and pricing method (us-east-1, on-demand, date retrieved).
- `data/calibration.json`: the file you are extending (created by T1; keep its shape).
- `tests/test_calibration.gd`: the schema test your entries must satisfy.

## Do
Add exactly these 8 entries to the `entries` object (7 lines each, one per price):

| key | AWS basis (record it in `"aws"`) | `"unit"` |
|---|---|---|
| `app_server.S` | EC2 `t3.small`, Linux, on-demand | `USD/hour` |
| `app_server.M` | EC2 `m6i.large`, Linux, on-demand | `USD/hour` |
| `app_server.L` | EC2 `m6i.2xlarge`, Linux, on-demand | `USD/hour` |
| `worker.S` | same instance type and price as `app_server.S` | `USD/hour` |
| `worker.M` | same instance type and price as `app_server.M` | `USD/hour` |
| `worker.L` | same instance type and price as `app_server.L` | `USD/hour` |
| `load_balancer.base` | ALB base capacity usage fee | `USD/hour` |

Each entry: `value` (the exact price, NOT rounded — rounding is display-only per docs/07:34), `unit`, `aws`, `source`, `retrieved` (today, `YYYY-MM-DD`).

Sources — open these in the browser, read the number off the page, and put the URL you actually used in `source`:
- EC2: `https://aws.amazon.com/ec2/pricing/on-demand/` (region: US East N. Virginia, OS: Linux). If the page is unusable, `https://instances.vantage.sh/aws/ec2/t3.small` (and the other two types) as fallback; record that URL.
- ALB: `https://aws.amazon.com/elasticloadbalancing/pricing/` (us-east-1 base rate).

If an instance type is not on the page, pick the closest size in the same family and record the id you actually used in `aws`. **Never write a price from memory.** If you cannot open any source for a row, add the entry with your best obtained number anyway only if you have one with a URL; otherwise add `"unverified": true` and list the row in your final report.

## Verify
- `factory test tests/test_calibration.gd` passes (it validates every entry in the file).
- Report a `key | value | unit | source` table of the 8 entries for the owner.

## Constraints
- Expected size: ~60 changed lines in `data/calibration.json` only. If much bigger, stop and report.
- Valid JSON (commas!), 4-space indent like the existing file.
- Don't touch: `sim/`, `game/`, `docs/`, tests.

## Out of scope
- RDS, ElastiCache, SQS, CloudFront prices (T4, T3). ALB LCU charges — base fee only.
