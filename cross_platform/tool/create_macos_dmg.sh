#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP="${1:-$ROOT/build/macos/Build/Products/Release/Voice.app}"
OUTPUT="${2:-$ROOT/build/installer/macos/Voice.dmg}"
APP_NAME="${MACOS_APP_NAME:-Voice}"
VOLUME_NAME="${MACOS_DMG_VOLUME_NAME:-Voice}"
BUILD_DIR="$ROOT/build/installer/macos"
STAGE="$BUILD_DIR/stage"
BACKGROUND_DIR="$STAGE/.background"
BACKGROUND="$BACKGROUND_DIR/background.pdf"
RW_DMG="$BUILD_DIR/${APP_NAME}-rw.dmg"
MOUNT_DIR=""

fail() {
  printf '%s\n' "error: $*" >&2
  exit 1
}

detach_mount() {
  local mount="$1"
  if [[ -n "$mount" && -d "$mount" ]] && mount | grep -q " on ${mount} "; then
    hdiutil detach "$mount" -quiet || hdiutil detach "$mount" -force -quiet || true
  fi
}

[[ -d "$APP" ]] || fail "App bundle not found: $APP"

mkdir -p "$BUILD_DIR"
detach_mount "/Volumes/$VOLUME_NAME"
rm -rf "$STAGE" "$RW_DMG" "$OUTPUT"
mkdir -p "$BACKGROUND_DIR"

"$ROOT/tool/render_dmg_background.swift" "$BACKGROUND"
ditto "$APP" "$STAGE/${APP_NAME}.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDRW \
  -fs HFS+ \
  "$RW_DMG" >/dev/null

attach_output="$(hdiutil attach "$RW_DMG" -nobrowse -noverify -noautoopen)"
MOUNT_DIR="$(printf '%s\n' "$attach_output" | awk -F '\t' '/Apple_HFS/ {print $NF; exit}')"
[[ -n "$MOUNT_DIR" && -d "$MOUNT_DIR" ]] || fail "Could not determine DMG mount point"

cleanup() {
  detach_mount "$MOUNT_DIR"
}
trap cleanup EXIT

SetFile -a V "$MOUNT_DIR/.background"

osascript <<APPLESCRIPT
tell application "Finder"
  tell disk "$VOLUME_NAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {180, 120, 1180, 800}

    set viewOptions to icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 128
    set text size of viewOptions to 13
    set background picture of viewOptions to POSIX file "$MOUNT_DIR/.background/background.pdf"

    set position of item "${APP_NAME}.app" to {305, 335}
    set position of item "Applications" to {695, 335}
    try
      set selection to {}
    end try

    update without registering applications
    delay 1
    close
  end tell
end tell
APPLESCRIPT

sync
detach_mount "$MOUNT_DIR"
trap - EXIT

hdiutil convert "$RW_DMG" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -o "$OUTPUT" >/dev/null

rm -rf "$RW_DMG"
printf '%s\n' "$OUTPUT"
