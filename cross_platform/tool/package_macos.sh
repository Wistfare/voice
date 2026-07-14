#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

flutter build macos --release

APP="$ROOT/build/macos/Build/Products/Release/Voice.app"
STAGE="$ROOT/build/installer/macos/stage"
OUTPUT="$ROOT/build/installer/macos/Voice.dmg"

rm -rf "$STAGE" "$OUTPUT"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/Voice.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create \
  -volname "Voice" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$OUTPUT"

echo "$OUTPUT"

