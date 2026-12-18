# 07 — AWS Calibration

**Status:** Method defined. The numbers are **still to research**. The values in [03 §9](./03-simulation-model.md#9-starting-numbers) are placeholders until this doc is filled in.

## Principle

**AWS numbers, generic names.** Every component's price, capacity and latency is based on a real AWS service, so what players learn about cost and scale carries over to the real world. The UI uses generic names ("Cache", "App Server"). The codex mentions the AWS equivalent.

There's no managed vs. self-hosted choice. Everything behaves like the managed AWS service.

## Component → AWS mapping

| Game component | AWS basis | Sizes map to |
|---|---|---|
| App Server S / M / L | EC2 (general purpose) | t3.small / m6i.large / m6i.2xlarge |
| Load Balancer | Application Load Balancer | Base hourly price + LCU usage |
| Cache S / M / L | ElastiCache for Redis | cache.t3.small / cache.m6g.large / cache.r6g.xlarge |
| DB Primary S / M / L | RDS (PostgreSQL or MySQL) | db.t3.medium / db.m6g.large / db.r6g.2xlarge, plus storage GB |
| DB Standby | RDS Multi-AZ | Roughly 2× the instance price |
| Read Replica | RDS read replica | Same as the instance size |
| Queue | SQS | Price per million requests |
| Worker | EC2 (or Lambda later) | Same as the App sizes |
| CDN | CloudFront | Per GB out + per 10k requests |
| Object Storage | S3 | Per GB stored + per request |
| Rate Limiter / WAF | AWS WAF | Per web ACL + per rule + per million requests |
| Autoscaling Group | EC2 Auto Scaling | Free itself. You pay for instances. |
| Monitoring / alerts | CloudWatch | Not charged in game (observability is a teaching goal, not a cost) |

## Pricing method

- **Source:** AWS on-demand pricing in **us-east-1**, recorded with the date retrieved.
- **Display:** real **$/month** on labels, using hourly price × 730.
- **Time compression:** a level represents a stretch of business time (e.g. one month), compressed into 2–10 real minutes. Per-tick cost = monthly price ÷ `ticks_per_month` for that level. Revenue uses the same compression, so the ratios stay true.
- **Round to friendly numbers** (e.g. $61.32 → $61). Exact cents don't teach anything.

## Capacity & latency method

Where public benchmarks exist, use them and cite the source:

| Quantity | Source type |
|---|---|
| Redis ops/s per node size | AWS ElastiCache docs/blogs, Redis benchmarks |
| RDS throughput | IOPS limits per instance/storage type (AWS docs). Convert IOPS to "units/s" with a documented assumption (e.g. a simple read ≈ 1–2 IOPS). |
| ALB / CloudFront / SQS limits | AWS service quotas docs (effectively unlimited for game purposes) |
| App Server req/s | No universal number. It depends on the app. Use a **documented assumption** (e.g. "a typical JSON API does ~X req/s per vCPU") and keep the per-endpoint `work` multipliers honest. |
| Latencies | In-AZ network ~<1 ms, cross-AZ ~1–2 ms, cross-region tens to hundreds of ms. Redis sub-ms. DB queries single-digit ms. Use published AWS figures. |
| Boot/provision times | EC2 launch (~1 min), RDS replica creation (minutes), ElastiCache node (minutes). **Compressed for fun** but kept in the right order: cache < app < replica < shard. |

### App req/s assumption

A typical JSON API serves **~150–350 req/s per vCPU** — the documented assumption the table row above asks for. Adopted working capacities: App S/M/L = **300 / 700 / 1,500 req/s**, matching the `03-simulation-model.md` §9 placeholders, i.e. ~150 / 350 / ~190 req/s/vCPU on t3.small (2 vCPU, treated conservatively at sustained CPU — burstable), m6i.large (2 vCPU) and m6i.2xlarge (8 vCPU). The per-endpoint `work` multipliers keep this honest. The vCPU counts and the req/s band await a published-benchmark pin (intended sources: `https://www.techempower.com/benchmarks/`, `https://aws.amazon.com/ec2/instance-types/`) — flagged pending owner verification; the authoring sandbox had no web access.

**Fun-wins rule:** times and capacities may be **scaled** for gameplay, but their **ratios and ordering** must match reality. A cache is ~10× faster than a DB, replicas take longer than app servers, and so on.

## Deliverable

A data file `data/calibration.json` (or `.tres`) with every number, plus a `source` and `retrieved` field for each. This doc's tables get filled in from it. The balancing script reads the same file.

## To do

- [ ] Research and record us-east-1 prices for every row in the mapping table
- [ ] Research capacity benchmarks (Redis, RDS IOPS) and write down the App req/s assumption
- [ ] Choose `ticks_per_month` per level type, and check that cash numbers stay readable
- [ ] Replace the placeholders in 03 §9, and re-run the Steady Growth sanity check with the real numbers
