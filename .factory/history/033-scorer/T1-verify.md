Verdict: PASS

## AC check
- AC1: ✅ `tests/sim/test_scorer.gd` proves all three clauses and each fails independently if its check breaks:
  - pass path: `test_clean_run_passes` (30 snaps, p99 0.100, err 0, cash 5).
  - p99 windows: `test_p99_breach_fails` (idx 12 → window tick 10, 0.160 > 0.150, reason has `p99`); `test_p99_at_target_passes` pins the ≤ rule (exactly 0.150 passes, so flipping `>` to `>=` at `sim/scorer.gd:28` fails it); the grace test pins WINDOW=10 (a 20-wide window would merge idx 3+13 into one failing window and break the grace-1 fail case).
  - error rate: `test_error_rate_fails` (0.31/30 = 0.01033 > 0.01, reason has `error`); `test_error_rate_diluted_passes` proves it's the whole-run mean, not per-tick.
  - cash: `test_negative_cash_fails` (last snap −1, reason has `cash`).
  - empty: `test_empty_fails`.
- Grace (docs/03 §10 "recovery grace of N windows"): `test_grace_windows` covers 1-fail/grace-1 pass, 2-fail/grace-1 fail, 2-fail/grace-2 pass; default 0 is exercised by `test_p99_breach_fails` (no grace key → single failing window fails).

Packet compliance: `const WINDOW := 10` kept; whole-run mean kept (not error/requests, per packet); `_num` accepts Snapshot or dict; `slice_result.gd(.uid)` deleted — `rg SliceResult|slice_result` returns nothing; only the specified call sites changed (`game/main.gd:96` one line, three in `test_slice_level.gd`); both new `.uid` files committed; no stars/was_in_debt/cash_target/bonus_event read; `sim/` pure (RefCounted, static, fully typed, no randomness).

Tests run: `factory test tests/sim/test_scorer.gd` → 8/8 (log confirms counts, not a 0-test pass); `factory test tests/sim/test_slice_level.gd` → 4/4 renamed tests pass unchanged; `factory gate --item 33 --task 1` → PASS (lint, test).

## Findings
- [nit] `tests/sim/test_scorer.gd:33-35`: `test_empty_fails` asserts only `passed == false`, not the specified `"no snapshots"` reason; a regression changing the reason string would slip through. Fix: add `assert_string_contains(str(res["reason"]), "no snapshots")`.
