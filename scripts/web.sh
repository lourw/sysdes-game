#!/usr/bin/env bash
# Export the web build to build/web/.
set -uo pipefail
cd "$(dirname "$0")/.."
version=$(godot --version | grep -oE '^[0-9.]+\.[a-z]+[0-9]*')
templates=${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version
if [ ! -f "$templates/web_nothreads_release.zip" ]; then
	echo "FAIL: Godot web export templates not found in $templates"
	echo "Install the $version export templates from https://godotengine.org/download"
	exit 1
fi
# Start clean, so a stale build can never look like a fresh one.
rm -rf build/web
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html || exit 1
for f in index.html index.wasm index.pck; do
	if [ ! -s "build/web/$f" ]; then
		echo "FAIL: the export did not write build/web/$f"
		exit 1
	fi
done
echo "Built build/web/ ($(du -sh build/web | cut -f1)). Run it with: make serve"
