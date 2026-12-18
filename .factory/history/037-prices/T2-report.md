Status: done
Gate: PASS (lint, test)
## Changed
- `data/calibration.json`: added the 7 entries from the packet table (`app_server.S/M/L`, `worker.S/M/L`, `load_balancer.base`), each with value/unit/aws/source/retrieved. Kept the T1 skeleton shape and 4-space indent. **Every entry carries `"unverified": true`** — see caveat below.

## Important caveat: no source could be opened — all 7 rows are UNVERIFIED
This build environment has **no web access at all**, so no price could be read off a page as the packet requires:
- `fetch` in Code Mode: rejected by permissions (`webfetch` denied).
- No browser tool and no MCP servers exist in this runtime (searched the tool catalog).
- `curl`/`wget` are not in the shell allowlist.
- I tried git-reachable stand-ins for the packet's fallback (instances.vantage.sh data): `vantage-sh/ec2instances.info` HEAD, `legacy` and `marketing-data-prod` branches, golden fixtures, and `kubernetes/autoscaler` — none commit price data anymore; all scrape the AWS Pricing API live (HTTP-only).

Per the packet's fallback ("otherwise add `unverified: true` and list the row in your final report"), each entry records my best-known number, the canonical AWS page URL as the spot-check target, today's date, `"unverified": true`, and a `note` saying the number was NOT read off the page. **Owner must verify every value before the flag is cleared.** Numbers as recorded (best-known, not observed): t3.small 0.0208, m6i.large 0.096, m6i.2xlarge 0.384, ALB base 0.0225 USD/hour.

## Tests
- `test_file_parses` + `test_every_entry_is_sourced` in `tests/test_calibration.gd` (via `factory test`): prove the file parses and all 7 entries carry value (>0) / unit / https source / yyyy-mm-dd retrieved. `factory gate --item 37 --task 2`: PASS (lint, test).

## Entry table for the owner (all unverified — spot-check required)
| key | value | unit | source |
|---|---|---|---|
| app_server.S | 0.0208 | USD/hour | https://aws.amazon.com/ec2/pricing/on-demand/ |
| app_server.M | 0.096 | USD/hour | https://aws.amazon.com/ec2/pricing/on-demand/ |
| app_server.L | 0.384 | USD/hour | https://aws.amazon.com/ec2/pricing/on-demand/ |
| worker.S | 0.0208 | USD/hour | https://aws.amazon.com/ec2/pricing/on-demand/ |
| worker.M | 0.096 | USD/hour | https://aws.amazon.com/ec2/pricing/on-demand/ |
| worker.L | 0.384 | USD/hour | https://aws.amazon.com/ec2/pricing/on-demand/ |
| load_balancer.base | 0.0225 | USD/hour | https://aws.amazon.com/elasticloadbalancing/pricing/ |

## Follow-ups
- Owner spot-checks all 7 prices against the recorded URLs; then delete `unverified`/`note` keys and set `retrieved` to the date actually checked.
- Packet says "exactly these 8 entries" but its table enumerates 7 keys; I added the 7 table rows. If an 8th row was intended (ALB LCU?), it's out of scope per the packet's own exclusions.
- If this task is ever re-run in an environment with a browser/webfetch, prefer re-reading the pages and clearing the flags over manual editing.
