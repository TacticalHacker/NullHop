#!/usr/bin/env bash
# Builds the web version (also the iPhone web app) into build/web/, ready for any static https host.
#
#   tools/build_web.sh            build
#   tools/build_web.sh --serve    build, then serve it at http://localhost:8060 to try in a browser
#
# Needs Godot 4.8 with its export templates (the Web ones are enough). Uses the "Web" export preset:
# single-threaded, so it runs on plain static hosting such as GitHub Pages and in iPhone Safari,
# with the progressive web app option on (manifest, offline cache, Home Screen icon).
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
OUT_DIR="build/web"

fail() { echo "error: $*" >&2; exit 1; }

[ -x "$GODOT" ] || command -v "$GODOT" >/dev/null || fail "Godot not found at $GODOT (set GODOT=/path/to/Godot)"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

echo "Importing assets..."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

echo "Exporting the web version..."
"$GODOT" --headless --path . --export-release "Web" "$OUT_DIR/index.html"

[ -f "$OUT_DIR/index.html" ] || fail "export did not produce $OUT_DIR/index.html"
[ -f "$OUT_DIR/index.manifest.json" ] || fail "no web app manifest: is progressive_web_app/enabled on in the Web preset?"

echo
echo "Built: $OUT_DIR ($(du -sh "$OUT_DIR" | cut -f1))"

if [ "${1:-}" = "--serve" ]; then
	echo "Serving at http://localhost:8060 (Ctrl+C to stop)"
	cd "$OUT_DIR" && python3 -m http.server 8060
fi
