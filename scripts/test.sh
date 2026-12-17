#!/usr/bin/env bash
# Run all GUT tests headless, or one file: scripts/test.sh tests/sim/test_x.gd
# Fails on failing tests, script errors, and runs where no test ran.
set -uo pipefail
cd "$(dirname "$0")/.."

log=$(mktemp)
trap 'rm -f "$log"' EXIT

# Registers new class_name scripts. Parse errors surface again in the GUT run.
if ! godot --headless --path . --import >"$log" 2>&1; then
	cat "$log"
	echo "FAIL: godot import failed"
	exit 1
fi

args=(-gexit)
if [ $# -gt 0 ]; then
	file=${1#./}
	if [ ! -f "$file" ]; then
		echo "FAIL: no such test file: $file"
		exit 1
	fi
	# An empty config stops .gutconfig.json from adding every other test.
	args+=(-gconfig= "-gtest=res://$file")
fi

godot --headless --path . -s addons/gut/gut_cmdln.gd "${args[@]}" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

if grep -qE 'SCRIPT ERROR|Parse Error' "$log"; then
	echo "FAIL: script errors in the output above"
	exit 1
fi
if ! sed 's/\x1b\[[0-9;]*m//g' "$log" | grep -qE '^Tests +[1-9]'; then
	echo "FAIL: no tests ran"
	exit 1
fi
exit "$status"
