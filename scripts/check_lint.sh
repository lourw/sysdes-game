#!/usr/bin/env bash
# Prove lint.sh catches impure files and allows pure ones.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

printf 'class_name NodeModel\nextends RefCounted\n# get_tree() in a comment is fine\n' >"$tmp/pure.gd"
scripts/lint.sh "$tmp" || { echo "FAIL: lint rejected a pure file"; exit 1; }

printf 'func f():\n\tget_tree().quit()\n' >"$tmp/impure.gd"
if out=$(scripts/lint.sh "$tmp"); then
	echo "FAIL: lint accepted get_tree()"
	exit 1
fi
grep -q 'impure.gd:2:' <<<"$out" || { echo "FAIL: lint did not name the file and line"; exit 1; }
echo "lint checks ok"
