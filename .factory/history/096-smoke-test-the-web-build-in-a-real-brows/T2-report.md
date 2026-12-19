Status: done
Gate: PASS (lint, test), on top of main 404c3c1
## Changed
- `web_tests/smoke.mjs`: fixed two bugs found by running it: the file server passed a callback to `createReadStream`, and startup read a value `waitFor` never returns.
- `web_tests/package.json`, `package-lock.json`: Playwright 1.66.1, npm-generated lockfile. 1.49.1 hung while unpacking Chromium under Node 26.
- `game/smoke.gd`: uses `main._launch`, because main moved Launch into the canvas toolbar.
- `Makefile`, `.gitignore`, `CLAUDE.md`, `web_tests/.gdignore`: as packeted.
## Tests
- `make test-web` run on the owner's machine after the rebase: exit 0, full build -> run -> result -> build loop.
- It saved build, run and result screenshots in `web_tests/screenshots/` (ignored by git).
- A page that only calls `console.error("x")`: `smoke.mjs` exits 1.
- `tests/game/test_smoke_mode.gd`: PASS.
## Follow-ups
- The factory sandbox still can't run `make test-web`; run it on the host.
