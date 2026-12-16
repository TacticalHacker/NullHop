#!/usr/bin/env bash
# Builds the signed Android APK: build/NullHop-<version>.apk plus a SHA-256 checksum file.
#
#   tools/build_android.sh
#
# Needs (see README, "Building the Android APK"): Godot 4.8 with its export templates, JDK 17 and
# the Android SDK. The signing key is read from ~/.nullhop-signing/keystore.env, which is kept
# outside the repository and must never be committed. Override locations with the variables below.
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
SIGNING_ENV="${SIGNING_ENV:-$HOME/.nullhop-signing/keystore.env}"

fail() { echo "error: $*" >&2; exit 1; }

[ -x "$GODOT" ] || fail "Godot not found at $GODOT (set GODOT=/path/to/Godot)"
[ -x "$JAVA_HOME/bin/keytool" ] || fail "JDK not found at $JAVA_HOME (set JAVA_HOME)"
[ -d "$ANDROID_HOME/build-tools" ] || fail "Android SDK not found at $ANDROID_HOME (set ANDROID_HOME)"
[ -f "$SIGNING_ENV" ] || fail "signing settings not found at $SIGNING_ENV"
# shellcheck disable=SC1090
source "$SIGNING_ENV"
[ -f "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ] || fail "release keystore missing: ${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-unset}"

# Version name comes from the export preset, so there is one place to change it.
VERSION=$(sed -n 's/^version\/name="\(.*\)"/\1/p' export_presets.cfg | head -1)
CODE=$(sed -n 's/^version\/code=\(.*\)/\1/p' export_presets.cfg | head -1)
[ -n "$VERSION" ] || fail "could not read version/name from export_presets.cfg"

mkdir -p build
OUT="build/NullHop-${VERSION}.apk"
rm -f "$OUT" "$OUT.idsig" "$OUT.sha256"

echo "Importing assets..."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

echo "Exporting Null Hop $VERSION (version code $CODE) ..."
"$GODOT" --headless --path . --export-release "Android" "$OUT"

[ -f "$OUT" ] || fail "export did not produce $OUT"

echo "Verifying signature..."
APKSIGNER=$(ls "$ANDROID_HOME"/build-tools/*/apksigner | sort -V | tail -1)
"$APKSIGNER" verify --verbose "$OUT" | head -6

(cd build && shasum -a 256 "$(basename "$OUT")" > "$(basename "$OUT").sha256")
echo
echo "Built: $OUT ($(du -h "$OUT" | cut -f1))"
cat "$OUT.sha256"
