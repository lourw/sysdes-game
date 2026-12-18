Status: done
Gate: PASS (lint, test)
## Changed
- Git-only change, zero file edits: `git revert --no-commit bd02061` + commit `5b9a38f` "feat(sim): T1 Drop T2-owned files from the CDN changeset". Removes the T2-owned files that fix-round 2 wrongly committed (`tests/sim/test_app_static.gd` + `.uid` deleted, `sim/components/app_sim.gd` comment edit undone), restoring the clean T1 changeset.
- `git diff d28fd85 HEAD --stat` is empty: HEAD tree is byte-identical to the clean T1 commit `d28fd85`.
- `git show --stat HEAD`: exactly 3 files changed, all T2-owned, all deletions/undo. `bd02061` remains reachable for T2 to restore its files from.
## Tests
- `factory test tests/sim/test_cdn.gd`: PASS (3/3), unchanged — `test_cdn_tables_and_relay`, `test_cdn_forwards_misses_to_origin` (client→cdn→app→db; cdn>app ≈ 50.0, ≈ 950.0 returned at edge, latency ≈ 0.01, error_rate 0.0), `test_cdn_without_origin_is_unroutable`. AC1 (95% edge / 5% origin) still proven.
- `factory gate --item 19 --task 1`: PASS (lint, test — full suite).
## Follow-ups
- T2 must re-commit `sim/components/app_sim.gd` comment edit and `tests/sim/test_app_static.gd` + `.uid` from `bd02061` as its own commit (per packet, that work is handed back to T2).
