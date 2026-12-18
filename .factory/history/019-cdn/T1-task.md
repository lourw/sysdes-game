## Goal
Restore T1's clean changeset on this branch with ONE git revert commit — zero file edits. The CDN sim itself (AC1) is already written, tested and committed in `d28fd85`; the only defect is that fix-round 2 also created `bd02061`, which commits T2-owned files (`sim/components/app_sim.gd` comment edit, `tests/sim/test_app_static.gd` + `.uid`) that this task was forbidden to touch. Revert `bd02061` so the branch tree equals `d28fd85` and T2's work is handed back to T2 as its own commit.

## Worktree state (read first)
- Branch `factory-wip/019-cdn`, HEAD = `bd02061` ("fix 2"), parent = `d28fd85` (the complete, clean T1 commit: `sim/components/cdn.gd` + `.uid`, `"cdn"` lines in `sim/components/registry.gd` and `sim/router.gd`, `tests/sim/test_cdn.gd` + `.uid` incl. the db-sink fix to `test_cdn_forwards_misses_to_origin`).
- `bd02061` touches ONLY the 3 T2-owned files (verified via `git show --stat bd02061`).
- Working tree is clean. `factory test tests/sim/test_cdn.gd` passes 3/3 on this HEAD.

## AC (verbatim)
- AC1: With a CDN, 95% of static requests return at the edge and 5% reach the origin. (Already implemented and asserted in `tests/sim/test_cdn.gd` at `d28fd85`; this task preserves it and proves it still passes.)

## Do
1. `git revert --no-commit bd02061` — the reverse-diff (removes `tests/sim/test_app_static.gd` + `.uid`, undoes the `app_sim.gd` comment edit) is now staged. Do NOT edit, create or restore any file yourself.
2. Commit with exactly: `git commit -m "feat(sim): T1 Drop T2-owned files from the CDN changeset"`.

## Verify
- `git diff d28fd85 HEAD --stat` → empty (the revert commit's tree is byte-identical to the clean T1 commit).
- `git show --stat HEAD` → exactly 3 files changed, all T2-owned, all deletions/undo.
- `factory test tests/sim/test_cdn.gd` → 3/3, unchanged: `test_cdn_tables_and_relay`, `test_cdn_forwards_misses_to_origin` (client→cdn→app→db; `cdn>app ≈ 50.0`, `1000.0 − cdn>app ≈ 950.0`, cdn `latency ≈ 0.01`, `error_rate == 0.0`), `test_cdn_without_origin_is_unroutable`.
- Then `factory test` and `factory gate`.

## Constraints
- The revert is the ONLY operation: no file edits, no `git reset`/`rebase`/`amend`/history rewrite (`bd02061` must stay reachable — T2 restores its files from it).
- Do NOT re-add or touch `sim/components/app_sim.gd`, `tests/sim/test_app_static.gd` beyond what the revert itself does; T2 owns and re-commits them next.
- Do NOT touch `game/`, docs, or any T1 code file; if the revert conflicts (tree unexpectedly dirty), STOP and report instead of hand-fixing.

## Out of scope
- Any change to CDN behavior, tests, GB billing (T3), App static charging (T2), UI palette, docs.
