#!/bin/zsh
# Build, sign, notarize, and staple the Wistfare Voice macOS DMG.
#
# Local one-time setup:
#   1. Create or install a Developer ID Application certificate for team 3GSWBRLMXS.
#      Xcode > Settings > Accounts > Manage Certificates > + > Developer ID Application
#   2. Store Apple notarization credentials once:
#        xcrun notarytool store-credentials voice-notary \
#          --apple-id you@wistfare.com \
#          --team-id 3GSWBRLMXS \
#          --password <app-specific-password>
#   3. Optional, when using a Developer ID provisioning profile:
#        cp Wistfare_Voice_Developer_ID.provisionprofile \
#          "$HOME/Library/MobileDevice/Provisioning Profiles/"
#
# Release command:
#   cd cross_platform
#   ./tool/notarize_macos.sh
#
# CI may use APPLE_ID, APPLE_TEAM_ID, and APPLE_APP_SPECIFIC_PASSWORD instead
# of the local keychain profile. See docs/distribution.md for GitHub secrets.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BUNDLE_ID="${MACOS_BUNDLE_ID:-com.wistfare.voice}"
TEAM_ID="${APPLE_TEAM_ID:-3GSWBRLMXS}"
APP_NAME="${MACOS_APP_NAME:-Voice}"
PROFILE_NAME="${MACOS_PROVISIONING_PROFILE_NAME:-Wistfare Voice Developer ID}"
ENTITLEMENTS="${MACOS_ENTITLEMENTS:-$ROOT/macos/Runner/Release.entitlements}"
APP="$ROOT/build/macos/Build/Products/Release/${APP_NAME}.app"
STAGE="$ROOT/build/installer/macos/stage"
DMG="$ROOT/build/installer/macos/${APP_NAME}.dmg"
TIMEOUT="${NOTARY_TIMEOUT:-45m}"

log() {
  printf '%s\n' "==> $*"
}

fail() {
  printf '%s\n' "error: $*" >&2
  exit 1
}

security_keychains=()
if [[ -n "${MACOS_SIGNING_KEYCHAIN:-}" ]]; then
  security_keychains=("$MACOS_SIGNING_KEYCHAIN")
fi

find_signing_identity() {
  if [[ -n "${MACOS_SIGNING_IDENTITY:-}" ]]; then
    printf '%s\n' "$MACOS_SIGNING_IDENTITY"
    return 0
  fi

  security find-identity -v -p codesigning "${security_keychains[@]}" \
    | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' \
    | head -n 1
}

decode_profile_value() {
  local plist="$1"
  local key="$2"
  /usr/libexec/PlistBuddy -c "Print $key" "$plist" 2>/dev/null || true
}

find_provisioning_profile() {
  if [[ -n "${MACOS_PROVISIONING_PROFILE_PATH:-}" ]]; then
    [[ -f "$MACOS_PROVISIONING_PROFILE_PATH" ]] || fail "MACOS_PROVISIONING_PROFILE_PATH does not exist: $MACOS_PROVISIONING_PROFILE_PATH"
    printf '%s\n' "$MACOS_PROVISIONING_PROFILE_PATH"
    return 0
  fi

  local profile_dir="$HOME/Library/MobileDevice/Provisioning Profiles"
  local expected_app_id="${TEAM_ID}.${BUNDLE_ID}"
  local file tmp name app_id

  for file in "$profile_dir"/*.provisionprofile(N) "$profile_dir"/*.mobileprovision(N); do
    tmp="$(mktemp)"
    if security cms -D -i "$file" > "$tmp" 2>/dev/null; then
      name="$(decode_profile_value "$tmp" ":Name")"
      app_id="$(decode_profile_value "$tmp" ":Entitlements:com.apple.application-identifier")"
      rm -f "$tmp"

      if [[ "$name" == "$PROFILE_NAME" || "$app_id" == "$expected_app_id" || "$app_id" == *".${BUNDLE_ID}" ]]; then
        printf '%s\n' "$file"
        return 0
      fi
    else
      rm -f "$tmp"
    fi
  done

  return 1
}

notary_args() {
  if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    printf '%s\0%s\0' "--keychain-profile" "$NOTARY_PROFILE"
  elif [[ -n "${APPLE_NOTARY_KEYCHAIN_PROFILE:-}" ]]; then
    printf '%s\0%s\0' "--keychain-profile" "$APPLE_NOTARY_KEYCHAIN_PROFILE"
  elif [[ -n "${APPLE_ID:-}" && -n "${APPLE_APP_SPECIFIC_PASSWORD:-}" && -n "${APPLE_TEAM_ID:-}" ]]; then
    printf '%s\0%s\0%s\0%s\0%s\0%s\0' "--apple-id" "$APPLE_ID" "--team-id" "$APPLE_TEAM_ID" "--password" "$APPLE_APP_SPECIFIC_PASSWORD"
  elif [[ -n "${APPLE_API_KEY_PATH:-}" && -n "${APPLE_API_KEY_ID:-}" && -n "${APPLE_API_ISSUER_ID:-}" ]]; then
    printf '%s\0%s\0%s\0%s\0%s\0%s\0' "--key" "$APPLE_API_KEY_PATH" "--key-id" "$APPLE_API_KEY_ID" "--issuer" "$APPLE_API_ISSUER_ID"
  else
    printf '%s\0%s\0' "--keychain-profile" "voice-notary"
  fi
}

sign_path() {
  local target="$1"
  shift

  sign_args=(--force --timestamp --options runtime --sign "$SIGNING_IDENTITY")
  if [[ -n "${MACOS_SIGNING_KEYCHAIN:-}" ]]; then
    sign_args+=(--keychain "$MACOS_SIGNING_KEYCHAIN")
  fi
  sign_args+=("$@")

  log "Signing ${target#$ROOT/}"
  codesign "${sign_args[@]}" "$target"
}

sign_nested_code() {
  local item

  while IFS= read -r -d $'\0' item; do
    sign_path "$item"
  done < <(find "$APP/Contents" -depth -type d \( -name "*.framework" -o -name "*.bundle" -o -name "*.xpc" -o -name "*.appex" \) -print0)

  while IFS= read -r -d $'\0' item; do
    [[ "$item" == "$APP/Contents/MacOS/"* ]] && continue
    if file -b "$item" | grep -q "Mach-O"; then
      sign_path "$item"
    fi
  done < <(find "$APP/Contents" \( -type d \( -name "*.framework" -o -name "*.bundle" -o -name "*.xpc" -o -name "*.appex" \) -prune \) -o -type f -print0)
}

SIGNING_IDENTITY="$(find_signing_identity)"
[[ -n "$SIGNING_IDENTITY" ]] || fail "No Developer ID Application signing identity found. Create one in Xcode or import the .p12 certificate first."
[[ -f "$ENTITLEMENTS" ]] || fail "Entitlements file not found: $ENTITLEMENTS"

log "Using signing identity: $SIGNING_IDENTITY"
if [[ "${MACOS_SKIP_BUILD:-0}" == "1" ]]; then
  log "Using existing release app"
else
  log "Building release app"
  flutter build macos --release
fi

[[ -d "$APP" ]] || fail "Build did not produce $APP"

if profile_path="$(find_provisioning_profile)"; then
  log "Embedding provisioning profile: ${profile_path#$HOME/}"
  cp "$profile_path" "$APP/Contents/embedded.provisionprofile"
else
  log "No Developer ID provisioning profile found; continuing without one"
fi

sign_nested_code
sign_path "$APP" --entitlements "$ENTITLEMENTS"

log "Verifying signed app"
codesign --verify --deep --strict --verbose=2 "$APP"

log "Creating DMG"
rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/${APP_NAME}.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$DMG"

sign_path "$DMG"

notary_submit_args=()
while IFS= read -r -d $'\0' arg; do
  notary_submit_args+=("$arg")
done < <(notary_args)

log "Submitting DMG to Apple notarization service"
xcrun notarytool submit "$DMG" "${notary_submit_args[@]}" --wait --timeout "$TIMEOUT"

log "Stapling notarization ticket"
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"

log "Verifying notarized DMG"
spctl --assess --type open --context context:primary-signature --verbose=4 "$DMG"

printf '%s\n' "$DMG"
