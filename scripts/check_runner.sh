#!/usr/bin/env bash
# Prove test.sh fails on a failing test, a script that does not parse, and an empty test file.
set -euo pipefail
cd "$(dirname "$0")/.."
f=tests/test_zz_runner_probe.gd
trap 'rm -f "$f" "$f.uid"' EXIT

expect_fail() {
	if scripts/test.sh ${2:-} >/dev/null 2>&1; then
		echo "FAIL: runner passed with $1"
		exit 1
	fi
	echo "ok: runner fails with $1"
}

printf 'extends GutTest\n\nfunc test_fails() -> void:\n\tassert_true(false)\n' >"$f"
expect_fail "a failing test"
expect_fail "a failing test in single-file mode" "$f"
printf 'extends GutTest\n\nfunc test_broken( -> void:\n' >"$f"
expect_fail "a parse error"
printf 'extends GutTest\n' >"$f"
expect_fail "no tests in the file" "$f"

# Single-file mode must run only that file, so a failing neighbour does not matter.
printf 'extends GutTest\n\nfunc test_fails() -> void:\n\tassert_true(false)\n' >"$f"
scripts/test.sh tests/test_smoke.gd >/dev/null 2>&1 || { echo "FAIL: single-file mode ran other tests"; exit 1; }
echo "ok: single-file mode runs only its file"
