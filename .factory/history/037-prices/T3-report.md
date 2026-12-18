Status: done
Gate: PASS (lint, test)
## Changed
- `data/calibration.json`: added the 6 packet entries (`cache.S/M/L`, `queue.requests`, `cdn.transfer`, `cdn.requests`), same shape as T2/T4 entries, 4-space indent, valid JSON. **All 6 carry `"unverified": true`** — see caveat. File now holds 19 entries. T2/T4 entries untouched.
- `tests/test_calibration.gd`: added `test_every_mvp_row_priced` asserting all 19 MVP keys with one assert per key and the key in each message (AC1 guard).
- `docs/07-aws-calibration.md`: dropped "(to confirm)" from the mapping-table header and removed "e.g." from the App Server / Cache / DB Primary rows; their instance lists now match the recorded entries exactly. Load Balancer, DB Standby, Read Replica, Queue, Worker and CDN cells already stated the recorded pricing basis verbatim, so their text was left as-is. Non-MVP rows untouched.

**Caveat — all 6 prices unverified.** The packet says to open the AWS pages in a browser, but this environment has no web access: no browser/webfetch tool exists, `fetch` in Code Mode returns "Permission denied: webfetch", and curl/wget are not on the allowed shell list (same condition T2 reported). Per the packet's fallback, each row records the URL it should be checked against, `retrieved` = 2026-12-17, and `"unverified": true` with an explanatory note. Rows needing owner spot-check: cache.S, cache.M, cache.L, queue.requests, cdn.transfer, cdn.requests.

Table of recorded values (to confirm against the sources):

| key | value | unit | source |
|---|---|---|---|
| cache.S | 0.0219 | USD/hour | https://aws.amazon.com/elasticache/pricing/ |
| cache.M | 0.0730 | USD/hour | https://aws.amazon.com/elasticache/pricing/ |
| cache.L | 0.2112 | USD/hour | https://aws.amazon.com/elasticache/pricing/ |
| queue.requests | 0.40 | USD/million requests | https://aws.amazon.com/sqs/pricing/ |
| cdn.transfer | 0.085 | USD/GB | https://aws.amazon.com/cloudfront/pricing/ |
| cdn.requests | 0.01 | USD/10k requests | https://aws.amazon.com/cloudfront/pricing/ |

Entries in file now: **19** (7 from T2, 6 from T4, 6 from T3).

## Tests
- `test_every_mvp_row_priced` in `tests/test_calibration.gd`: proves every MVP mapping row (19 keys) has an entry in `data/calibration.json` (AC1). Fails naming the missing key if an entry is dropped.
- `factory test tests/test_calibration.gd`: PASS (all three tests). `factory gate --item 37 --task 3`: PASS (lint, test).

## Follow-ups
- Owner spot-checks the 6 new prices (and T2/T4's 13) against the recorded URLs, then clears the `unverified`/`note` keys and sets `retrieved` to the date actually checked — the same pending pass T2/T4 left. If this task is re-run with web access, prefer re-reading the pages over manual editing.
- cdn.transfer/queue.requests/cdn.requests notes state free-tier allowances don't change the list price, per packet.
