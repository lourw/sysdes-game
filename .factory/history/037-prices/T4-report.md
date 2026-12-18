Status: done
Gate: PASS (lint, test)
## Changed
- `data/calibration.json`: added the 6 RDS entries from the packet table (`db_primary.S/M/L`, `db_primary.storage`, `db_standby`, `read_replica`), each with value/unit/aws/source/retrieved, in table order, 4-space indent. 54 insertions, no other files touched. **Every entry carries `"unverified": true`** — see caveat below.

## Price table for the owner

| key | value | unit | source |
|---|---|---|---|
| `db_primary.S` | 0.072 | USD/hour | https://aws.amazon.com/rds/postgresql/pricing/ |
| `db_primary.M` | 0.152 | USD/hour | https://aws.amazon.com/rds/postgresql/pricing/ |
| `db_primary.L` | 0.868 | USD/hour | https://aws.amazon.com/rds/postgresql/pricing/ |
| `db_primary.storage` | 0.115 | USD/GB-month | https://aws.amazon.com/rds/postgresql/pricing/ |
| `db_standby` | 2.0 | multiplier of db_primary price | https://aws.amazon.com/rds/postgresql/pricing/ |
| `read_replica` | 1.0 | multiplier of db_primary price | https://aws.amazon.com/rds/postgresql/pricing/ |

## Unverified rows (all 6 — packet-listed)
**No page could be opened: webfetch is permission-denied in this build environment, curl is not on the allowed command list, and there is no browser.** This is the same constraint T2 recorded. Per the packet's fallback ("If a number can't be confirmed from an opened page, add `unverified: true` and list that row"), every row above is flagged and the `note` field says so.

- All four `db_primary.*` values are best-known us-east-1 figures, NOT read off the pricing page. Spot-check against the Instance and Storage tabs (US East N. Virginia, PostgreSQL, Single-AZ) and correct in place.
- `db_standby` = 2.0 and `read_replica` = 1.0 were NOT obtained by dividing two prices on the page (the packet says not to do this blind — flagging that it could not be done at all). They encode AWS's documented billing model: Multi-AZ = 2x Single-AZ for the same instance; a read replica is billed at the same Single-AZ instance rate. The `note` fields say which two prices to divide to confirm.
- After spot-checking: fix any wrong values, delete the `unverified`/`note` keys, set `retrieved` to the date actually checked.

## Tests
- `test_file_parses` in `tests/test_calibration.gd`: proves the extended file is valid JSON with region us-east-1 and a Dictionary of entries.
- `test_every_entry_is_sourced` in `tests/test_calibration.gd`: proves all 13 entries (incl. the 6 new ones) carry numeric value > 0, non-empty unit, https source, and a yyyy-mm-dd retrieved date.

## Follow-ups
- Owner spot-check of the 6 prices (this is the T2 pattern; the flags cannot be cleared from inside a no-web build). If a later task runs with browser/webfetch, prefer re-reading the pricing page and clearing the flags over manual editing.
- Docs/07:34 says "exact prices, not rounded"; the recorded values follow the packet's stated instance types but their exactness is unconfirmed (see above).
