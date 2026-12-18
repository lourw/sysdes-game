Verdict: PASS

## AC check
- AC1: ✅ All 7 MVP rows of docs/07:15-22 covered by T2's scope (App Server S/M/L, Worker S/M/L, ALB base) have us-east-1 on-demand prices in data/calibration.json with value, unit, aws, source, retrieved=2026-12-17. `factory test tests/test_calibration.gd` PASS (test_every_entry_is_sourced asserts value>0 numeric, non-empty unit, https source, valid date for every entry; fails if any is corrupted). `factory gate --item 37 --task 2` PASS (lint, test). Values are unrounded exact hourly rates (0.0208/0.096/0.384/0.0225); workers mirror app_server per packet; ALB base-only per out-of-scope. Only data/calibration.json touched (+65 lines, ~expected). No sim/game/docs/tests changes.

## Findings (FAIL only if at least one is blocking)
- [nit] `data/calibration.json:6-72`: all 7 entries carry `"unverified": true` — builder had no web access, used the packet's sanctioned fallback and listed rows for owner spot-check. Numbers match known AWS list prices but nobody (builder or verifier) read them off the page; owner must clear the flags before merge.
- [nit] `tests/test_calibration.gd:55`: test_every_entry_is_sourced iterates whatever entries exist — deleting a key passes vacuously; the 7 required keys are not asserted present. Pre-existing T1 test, untouchable per packet; AC1 presence checked manually here.
- [nit] Packet prose says "8 entries" but its own table lists 7; diff matches the table exactly. Likely a packet miscount, not a missing row.
