## Goal
Lock in AC2 with a regression test: with no CDN in the design, static traffic lands on the App Server and consumes its capacity (the App serves it itself, docs/03 §5 App row), and refresh the stale comment in `app_sim.gd`. Behavior-lock task: no logic changes — both deliverables already exist, verified and green, in git commit `bd02061`. Restore them from that commit and commit them as T2's own changeset.

## Worktree state (read first)
- The 3 deliverable files are NOT in the working tree: T1's revert commit removed them (they had been miscommitted in `bd02061`, which T1 reverted to keep its own changeset clean). `bd02061` is still reachable in history.
- `git show bd02061` → exactly: the 3-line refreshed comment edit in `sim/components/app_sim.gd` (lines ~105-108) and the finished `tests/sim/test_app_static.gd` (+ `.uid`). That content is the deliverable, byte for byte.
- T1 is committed before you (deps): the branch contains `sim/components/cdn.gd`, `registry.gd`/`router.gd` `"cdn"` entries and `tests/sim/test_cdn.gd` (3/3 passing).

## AC (verbatim)
- AC2: Without a CDN, static requests use App Server capacity.

## Read first (only these; use the line ranges)
- `git show bd02061:tests/sim/test_app_static.gd` — the finished test file; compare it to Verify after restoring.
- `sim/components/app_sim.gd:105-108` (after restore) — the refreshed comment ("static is absent: with no CDN the App absorbs and serves it (docs/03:224); with a CDN it rides the client→cdn→app path...").
- `sim/simulator.gd:129-131` — why the test wires a db sink: a terminal non-sink App counts its whole throughput as errors. Routing (the no-CDN half of AC2) is already covered by `tests/sim/test_router.gd:44-46`; do not duplicate it.

## Do
1. Restore the files byte-exactly: `git checkout bd02061 -- sim/components/app_sim.gd tests/sim/test_app_static.gd tests/sim/test_app_static.gd.uid` (this also stages them). Do NOT retype or rewrite the files.
2. Verify against Read first: the 3-line comment in `app_sim.gd` (comment-only, no logic changes, no CDN-awareness branches) and the test file matching Verify. Adjust only on mismatch — there should be none.
3. Commit ONLY the staged 3 files: `git commit -m "feat(sim): T2 Charge static work to the App when there is no CDN"`.

## Verify
- `test_app_absorbs_static`: `ComponentRegistry.create("app", {"size": "M"}, {})` → `forward_classes()` does not contain `"static"` and equals `["api", "read", "write", "job"]` (the absence IS the serve-it-itself rule; docs/03:224).
- `test_static_loads_app_capacity`: design client→app→db (app `{"size": "S"}` → μ 300, `sim/components/app_sim.gd:21-23`; db `{"size": "M"}` sink so the App is not terminal — simulator.gd:129-131), level `{"curve": [[0, 400.0], [300, 400.0]], "read_share": 1.0}` (no noise → exact). Step twice: `nodes["app"]["rho"] ≈ 400.0 / 300.0` — the App's capacity is charged with the static load; `nodes["app"]["unroutable"]` does not contain `"static"` (served, not errored); `error_rate == 0.0`.
- `factory test tests/sim/test_app_static.gd` → 2/2, then `factory test` and `factory gate`.

## Constraints
- Expected size: 3 files, +43/−2 lines total, all arriving via the one `git checkout bd02061 --` command. Any hand-written diff → stop and report.
- Tabs, static types, no `sim/` logic changes — if a test fails, report instead of rewriting simulator internals.
- Do NOT add CDN-awareness branches to `app_sim.gd` (the App never wires to a CDN).
- Do NOT touch T1's files (`sim/components/cdn.gd`, `registry.gd`, `router.gd`, `tests/sim/test_cdn.gd`) — T1 owns and has committed them.

## Out of scope
- "Serves static is slow and costly" tuning (extra μ penalty or per-static cost) — docs give no numbers; needs an owner decision.
- Per-class flow splitting in the tick loop; UI palette changes; the client→cdn→app path (T1).
