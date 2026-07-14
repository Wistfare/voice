# Distribution

Wistfare Voice currently ships desktop artifacts from the Flutter project. Mobile App Store and Google Play work is postponed until the mobile product experience is designed and implemented.

## Desktop Targets

The maintained release targets are:

- macOS desktop DMG from `cross_platform/`.
- Windows x64 bundle/zip from `cross_platform/`.
- Linux x64 tarball from `cross_platform/`.

The old Swift/macOS app release path has been removed.

## Local Packaging

macOS:

```bash
cd cross_platform
./tool/package_macos.sh
```

This local command creates an unsigned DMG for smoke testing. Wistfare release
DMGs use Developer ID signing and Apple notarization:

```bash
cd cross_platform
./tool/notarize_macos.sh
```

Windows:

```powershell
cd cross_platform
.\tool\package_windows.ps1
```

Linux:

```bash
cd cross_platform
./tool/package_linux.sh
```

## GitHub Actions Builds

GitHub Actions must stay at the repository root in `.github/` for GitHub to discover workflows, issue templates, PR templates, and CODEOWNERS. The workflow jobs themselves are scoped to `cross_platform/` or `backend/`.

Public repositories can use standard GitHub-hosted runners without Actions minute charges. This repository intentionally uses standard runner labels only:

- `ubuntu-latest`
- `windows-latest`
- `macos-14`

GitHub documents `macos-14` for public repositories as a standard arm64 M1 runner, which fits the Apple Silicon MLX engine checks without using larger paid runners.

CI runs on pushes and pull requests:

- Flutter analyze and tests.
- Flutter desktop build smoke checks for Linux, Windows, and macOS.
- Backend lint and tests.
- macOS MLX engine tests on a macOS arm64 runner.

Release builds run on `v*` tags and manual dispatch:

```bash
git tag v0.2.0
git push origin v0.2.0
```

The release workflow publishes:

- `Voice-macos-<version>.dmg`
- `Voice-windows-x64-<version>.zip`
- `Voice-linux-x64-<version>.tar.gz`

## Signing

Current release automation builds desktop artifacts. macOS release artifacts are
signed and notarized when the Apple credentials below are configured.

- macOS: Developer ID Application signing, notarization, and stapling for the Flutter `.app`/DMG.
- Windows: Authenticode signing for the executable and installer.
- Linux: package signing or repository signing depending on the chosen package format.

Certificates, app-specific passwords, private keys, and store credentials must live in encrypted secrets or platform signing systems, never in git.

### macOS Developer ID Setup

Apple Developer resources for the desktop app:

- Team ID: `3GSWBRLMXS`
- Bundle ID: `com.wistfare.voice`
- App ID name: `Wistfare Voice`
- Developer ID provisioning profile name: `Wistfare Voice Developer ID`

This direct-download DMG path does not require an App Store Connect app record,
so App Store Connect can still show `No Apps`. Create an App Store Connect app
only if Wistfare decides to distribute through the Mac App Store.

Local signing uses the Developer ID Application certificate in Keychain Access.
Local notarization uses a stored `notarytool` profile:

```bash
xcrun notarytool store-credentials voice-notary \
  --apple-id you@wistfare.com \
  --team-id 3GSWBRLMXS \
  --password <app-specific-password>
```

The optional Developer ID provisioning profile may be installed at:

```text
~/Library/MobileDevice/Provisioning Profiles/<profile-uuid>.provisionprofile
```

The notarization script auto-detects the Developer ID certificate and the
`Wistfare Voice Developer ID` profile. If the profile is absent, the script
continues without embedding one; Developer ID notarization only needs a profile
when the app uses entitlements that require one.

### GitHub Release Secrets

The macOS release job requires these encrypted repository or organization
secrets:

- `MACOS_CERTIFICATE_P12_BASE64`: base64-encoded Developer ID Application `.p12`.
- `MACOS_CERTIFICATE_PASSWORD`: password for the `.p12` export.
- `APPLE_ID`: Apple ID used for notarization.
- `APPLE_TEAM_ID`: `3GSWBRLMXS`.
- `APPLE_APP_SPECIFIC_PASSWORD`: app-specific password for `notarytool`.

Optional:

- `MACOS_PROVISIONING_PROFILE_BASE64`: base64-encoded `Wistfare Voice Developer ID` `.provisionprofile`.

Create the base64 values on macOS with:

```bash
base64 -i DeveloperIDApplication.p12 | pbcopy
base64 -i Wistfare_Voice_Developer_ID.provisionprofile | pbcopy
```

## Public Repository Checklist

Before publishing:

- Review `git status`.
- Verify no `.env`, local database, recording, app-specific password, token, signing key, or generated build output is staged.
- Run relevant frontend, backend, and engine tests.
- Keep the MIT license in the repository root.
