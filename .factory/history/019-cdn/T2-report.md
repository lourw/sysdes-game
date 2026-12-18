Status: done
Gate: PASS (lint, test)
## Changed
- `tests/sim/test_app_static.gd` + `.uid`: restored byte-exactly from `bd02061` via `git checkout bd02061 -- ...` (no retyping); the AC2 regression test.
- `sim/components/app_sim.gd`: restored the refreshed 3-line `forward_classes()` comment from `bd02061` (comment-only, docs/03:224 + client→cdn→app note; no logic changes, no CDN-awareness branches).
- Committed as `ef8b956` "feat(sim): T2 Charge static work to the App when there is no CDN": exactly 3 files, +43/−2, matching the packet's expected size. `git diff bd02061 HEAD` is empty; working tree clean.
## Tests
- `test_app_absorbs_static` in `tests/sim/test_app_static.gd`: proves `static` is absent from the App's `forward_classes()` and the list is exactly `["api", "read", "write", "job"]` — the absence IS the serve-it-itself rule.
- `test_static_loads_app_capacity` in `tests/sim/test_app_static.gd`: proves with no CDN the 400 req/s static load charges the App's 300 req/s capacity (rho ≈ 400/300, db sink wired so the App is not terminal), `unroutable` has no `static`, and `error_rate == 0.0`.
- `factory test tests/sim/test_app_static.gd` → PASS; `factory gate --item 19 --task 2` → PASS (lint, test).
## Follow-ups
- None. "Serves static is slow and costly" tuning stays out of scope per packet (needs owner decision; docs give no numbers).
