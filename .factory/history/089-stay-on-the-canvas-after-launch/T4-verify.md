Verdict: PASS

## AC check
- AC5: ✅ `test_new_app_serves_after_65_ticks` asserts `int(s.nodes["app"]["servers"])==1` at tick 59 and `==2` at tick 65 (fails if the key is missing — `int(null)`=0 — or captured before `_advance_operations`); `test_app_count_shows_live_servers` asserts `CountRow/Count` shows "3" after `show_metrics({"servers": 3, ...})` (fails if the label write is removed). Full chain verified: simulator.gd:350 advances ops before the forward loop, :413 sets `res["servers"]` from `sim.model.servers`, `snapshot.to_dict()` passes `nodes` wholesale, run_view.gd:113 hands it to `show_metrics`, component_node.gd:61-62 writes the label (guarded on `_count_label != null` and `metrics.has("servers")`).

## Findings (FAIL only if at least one is blocking)
- none blocking.
- [nit] `game/build/component_node.gd:59`: the new comment cites "docs/03:212" while the doc edit landed at docs/03-simulation-model.md:212 — accurate now, but line-number references in comments go stale on the next doc edit; a section anchor would survive better.

## Notes
- Tests ran fully per .factory logs: sim 13/13 (187 asserts, incl. the extended test), hud 5/5 (120 asserts, incl. the new test). `factory gate --item 89 --task 4`: PASS lint + test.
- Scope: 5 files, ~15 added lines — within the ~30/5-file budget; `addons/` and `game/run/` untouched; sim stays pure (int assigned into a Dictionary, static types intact); no debug code left.
- Direct label write (not `set_count`) cannot corrupt build mode: run-view widgets are created fresh per run (run_view.gd:95-100) and build view sets counts via `set_count` on its own widgets (build_view.gd:112).
