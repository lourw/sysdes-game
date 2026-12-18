Verdict: PASS

## AC check
- AC1: ✅ Cache/DB capacity entries (T1: `cache.[SML].capacity`, `db_primary.[SML].capacity` at data/calibration.json:89-201) exist and `test_every_entry_is_sourced` (tests/test_calibration.gd:54) enforces an https `source` + valid `retrieved` on every entry — real assertions, fails if any citation is dropped. App req/s assumption is documented in docs/07-aws-calibration.md:49-51 (`### App req/s assumption`), directly after the method table and before the fun-wins rule, 4 added lines (< 8). It states the ~150–350 req/s/vCPU band, adopted 300/700/1,500 (verified against docs/03 §9 placeholder at docs/03-simulation-model.md:352), per-vCPU math ~150/350/~190 with the burstable-t3.small treatment, the `work`-multiplier honesty note, and both intended benchmark URLs flagged pending owner verification.

## Evidence
- `factory test tests/test_calibration.gd` → PASS (proves JSON parses, schema holds for all 3 new entries).
- `factory gate --item 38 --task 2` → PASS (lint, test).
- Diff scope: exactly 2 files, +31 lines (data/calibration.json +27, docs/07 +4) — within the ~33-line budget; sim/, game/, tests untouched.
- 3 entries interleaved after their price entries with the exact fixed keys T3 reads; values 300/700/1500, unit `req/s`, aws strings, techempower source, retrieved 2026-12-18, notes carry band + vCPU counts + burstable treatment + required "UNVERIFIED: web access unavailable in the authoring environment" text, `"unverified": true`. Arithmetic checks: 300/2=150 (floor), 700/2=350 (ceiling), 1500/8=187.5≈~190 (inside band). 4-space indent, valid JSON.

## Findings
- none blocking. No leftover debug code, no tautological tests.
- [nit] tests/test_calibration.gd: no test asserts the presence of `app_server.*.capacity` keys yet; per packet this is intentional (T3's test reads them), noted only so T3 actually adds it.

## Owner follow-up (report, not a task)
All three `app_server.*.capacity` entries are `unverified`: vCPU counts and the 150–350 req/s/vCPU band need a web pass against techempower.com/benchmarks and aws.amazon.com/ec2/instance-types to lift the flags.
