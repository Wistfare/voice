#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

flutter build linux --release

OUTPUT="$ROOT/build/installer/linux"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
mkdir -p "$OUTPUT"
tar -C "$BUNDLE" -czf "$OUTPUT/Voice-linux-x64.tar.gz" .

echo "$OUTPUT/Voice-linux-x64.tar.gz"

