Verdict: PASS

## AC check
- AC1: ✅ `test_every_mvp_row_priced` (tests/test_calibration.gd:83) loads the real
  data/calibration.json and asserts all 19 MVP keys, one assert per key with the key
  in the message. Deleting any entry fails the test — not tautological. File contains
  exactly those 19 entries, region us-east-1, pricing_model on-demand.
  Focused run: 3/3 passed, 217 asserts. Gate (lint+test): PASS.

## Packet conformance
- 6 entries added with the exact keys/units of the packet table; `aws` basis matches
  (cache.t3.small / cache.m6g.large / cache.r6g.xlarge, SQS standard tier, CloudFront
  US/Europe transfer, CloudFront requests). Sources are the packet URLs,
  retrieved 2026-12-17. Values not rounded (0.0219/0.0730/0.2112/0.40/0.085/0.01).
- Docs table: "(to confirm)" dropped from header, "e.g." dropped from the three rows
  that had it (App Server, Cache, DB Primary); recorded rows without "e.g." content
  untouched; non-MVP rows (Object Storage, WAF, Autoscaling, Monitoring) untouched.
- Diff is purely additive to entries; T2/T4 entries unmodified. 88 changed lines
  across 3 files (~75 expected, not "much bigger"). Valid JSON, 4-space indent.

## Findings
- [nit] `tests/test_calibration.gd:6`: stale header comment — "With the empty
  skeleton both tests pass; the loop test turns real once T2-T4 record prices" no
  longer describes the 3-test, fully-populated file.

## Owner attention (not a rule violation)
- All 6 new rows carry `"unverified": true` — the packet's explicit fallback for a
  build environment with no web access, consistent with T2/T4 rows. Every price in
  the file (all 19) therefore still awaits owner spot-check against the recorded
  URLs; notes say to clear the flags after spot-checking.
