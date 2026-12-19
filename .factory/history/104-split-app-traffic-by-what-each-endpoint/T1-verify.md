Verdict: PASS

## AC check
- AC2: ✅ `test_fallback_without_endpoints` asserts read_share 0.9 -> (0.9, 0.1, 0) and default -> (1.0, 0.0, 0). Cross-checked against legacy semantics in `sim/components/app_sim.gd:17-20` (read fraction = read_share, writes = 1 - read_share, no jobs), so "today's numbers" is real, not just self-consistent. If the fallback changed, the test fails.

## Evidence
- Focused tests: `factory test tests/sim/test_request_mix.gd` -> PASS.
- Full gate: `factory gate --item 104 --task 1` -> PASS (lint, test).
- Hand-computed the packet's Verify cases against `sim/endpoints.gd:12-32`: 0.9x3 read / 0.1x(write+enqueue) -> 2.7/0.1/0.1; 1.8+0.2 shares -> 5.4/0.2/0.2 divided by 2.0 -> same. `test_per_request_unnormalized_shares` would fail if the share-sum division were dropped; the two fallback tests would fail on wrong fallback values. No tautologies.
- Packet coverage complete: endpoint mix, unnormalized shares, no endpoints, endpoints-without-work, zero share sum all tested. `.uid` files committed (4 files, diff stat). No other sim files touched; helper is RefCounted/static, no randomness, statically typed -> purity lint passes.
- Zero-share-sum guard uses `<= 0.0` (`sim/request_mix.gd:22`), which also covers negative shares -> no division by zero.

## Findings
- [nit] `sim/request_mix.gd:22`: endpoints whose only work is `static` (or unknown ops) yield a non-empty `classes` dict, so no fallback fires and the helper returns read/write/job = 0/0/0. Defensible per spec (expand_all/share_sum literally gives 0), but untested; one line in `test_fallback_endpoints_without_work` would pin the intent.

Scope: 28-line helper + 67-line test, matches the ~35-line estimate; no scope creep.
