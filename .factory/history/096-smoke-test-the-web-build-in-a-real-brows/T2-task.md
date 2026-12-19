## Goal
Play one full loop in headless Chromium with the real mouse, with one command.

## Read first (only these)
- `Makefile`, `scripts/web.sh`, `.gitignore`
- `CLAUDE.md`: the Commands table
- `game/smoke.gd` (`report`): the messages

## Do
- Add a `web_tests/` folder with an empty `.gdignore` (so Godot never imports `node_modules`), a `package.json` that pins `playwright`, its lock file, and `smoke.mjs`. Ignore `web_tests/node_modules/` and `web_tests/screenshots/` in git.
- `smoke.mjs <folder>`: serve the folder on a free local port with Node's `http` module (send `application/wasm` for `.wasm`), open `/?smoke=1` in headless Chromium at 1280x720 with software WebGL (`--use-angle=swiftshader --enable-unsafe-swiftshader`), and read the newest `smoke:` JSON from the console for state and positions. At 1280x720 they are page coordinates. With `page.mouse`, click `add_app` and `add_db`, drag `client_1.out` to `app_1.in` and `app_1.out` to `db_1.in` (in about 10 steps), wait for `launch` to be listed and click it, wait for the state "result", then click `retry` and wait for "build". Save `screenshots/<state>.png` once each for build (after wiring), run and result. Exit 1 on a console error, a page error, or a step that takes over 30 s. Always close the browser and server.
- Add `make test-web`: run `make web`, `npm ci` and `npx playwright install chromium` in `web_tests/`, then `node smoke.mjs ../build/web`.
- Add the command to the table in `CLAUDE.md`.

## Verify
- `make test-web` exits 0 and writes three PNG files. Look at them: each shows the game, not a blank page.
- Make a temporary folder whose `index.html` only calls `console.error("x")`; `node smoke.mjs <folder>` exits 1.
- Report both results. Then the full gate must pass.

## Constraints
- Expected size: ~80 changed lines, not counting the lock file. If it's much bigger, stop and report.
- If Chromium can't be downloaded or started here, report the task as blocked. Don't skip or fake the run.
- Don't touch: `sim/`, `game/`, `addons/`, the factory gate
