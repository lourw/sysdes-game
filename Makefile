.PHONY: setup test test-file lint web serve test-web test-runner test-lint

setup:
	godot --headless --path . --import

test:
	@scripts/test.sh

# make test-file FILE=tests/sim/test_x.gd
test-file:
	@test -n "$(FILE)" || { echo "usage: make test-file FILE=tests/..."; exit 2; }
	@scripts/test.sh "$(FILE)"

lint:
	@scripts/lint.sh

web:
	@scripts/web.sh

# Then open http://localhost:8060
serve:
	python3 -m http.server 8060 --bind 127.0.0.1 -d build/web

# One full loop (build -> run -> result -> build) in headless Chromium.
test-web: web
	cd web_tests && npm ci && npx playwright install chromium
	cd web_tests && node smoke.mjs ../build/web

# Checks of the checks: run these after changing scripts/
test-runner:
	@scripts/check_runner.sh

test-lint:
	@scripts/check_lint.sh
