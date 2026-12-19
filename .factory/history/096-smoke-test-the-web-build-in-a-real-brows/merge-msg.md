Add a smoke mode and a headless-browser test for the web build.

With ?smoke=1 (or --smoke) the game prints one `smoke: <json>` line per
report change — its state plus viewport positions of every visible button
and port — and shortens the level to 60 ticks; without the flag nothing
changes. `make test-web` then plays one full loop (add, wire, Launch,
result, Retry) in headless Chromium with Playwright's real mouse, exits
non-zero on any console/page error or missing step, and saves build, run
and result screenshots.
