#!/usr/bin/env bash
# Keep sim/ pure: no nodes, no scene tree, no game/ imports. Usage: lint.sh [dir]
set -uo pipefail
cd "$(dirname "$0")/.."
dir=${1:-sim}
bad=0
while IFS= read -r -d '' f; do
	# Strip comments but keep line numbers.
	if hits=$(sed 's/#.*//' "$f" | grep -nE '\b(Node|Node2D|Control|SceneTree|get_tree)\b|res://game'); then
		sed "s|^|$f:|" <<<"$hits"
		bad=1
	fi
done < <(find "$dir" -name '*.gd' -print0)
if [ "$bad" -ne 0 ]; then
	echo "FAIL: scripts in $dir/ must not depend on nodes, the scene tree or game/"
	exit 1
fi
