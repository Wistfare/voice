#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ "${MACOS_SKIP_BUILD:-0}" == "1" ]]; then
  echo "Using existing release app"
else
  flutter build macos --release
fi

APP="$ROOT/build/macos/Build/Products/Release/Voice.app"
OUTPUT="$ROOT/build/installer/macos/Voice.dmg"

"$ROOT/tool/create_macos_dmg.sh" "$APP" "$OUTPUT"
