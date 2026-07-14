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

Current release automation builds desktop artifacts. Production signing can be added without changing the repo layout:

- macOS: Developer ID Application signing, notarization, and stapling for the Flutter `.app`/DMG.
- Windows: Authenticode signing for the executable and installer.
- Linux: package signing or repository signing depending on the chosen package format.

Certificates, app-specific passwords, private keys, and store credentials must live in encrypted secrets or platform signing systems, never in git.

## Public Repository Checklist

Before publishing:

- Review `git status`.
- Verify no `.env`, local database, recording, app-specific password, token, signing key, or generated build output is staged.
- Run relevant frontend, backend, and engine tests.
- Keep the MIT license in the repository root.
