.PHONY: setup test test-file lint test-runner test-lint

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

# Checks of the checks: run these after changing scripts/
test-runner:
	@scripts/check_runner.sh

test-lint:
	@scripts/check_lint.sh
