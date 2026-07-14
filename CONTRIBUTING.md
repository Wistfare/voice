# Contributing to Wistfare Voice

Thanks for helping build Wistfare Voice. This repo is now scoped to the Flutter desktop frontend, platform-specific local engines, and the FastAPI backend. The old Swift native app is retired and should not be reintroduced without a deliberate project decision.

## Project Boundaries

- `cross_platform/` is the public desktop client for macOS, Windows, and Linux.
- `cross_platform/engines/macos_mlx/` is the Apple Silicon local engine using Python and MLX.
- `backend/` is the control plane for Google auth, billing, entitlements, and hosted note understanding.
- Mobile targets are postponed. Do not add Android/iOS release work until the mobile UX is designed and accepted.
- Secrets, customer data, local databases, local recordings, and signing credentials never belong in git.

## Development Setup

Frontend:

```bash
cd cross_platform
flutter pub get
flutter analyze
flutter test
flutter run -d macos
```

Backend:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

Use the backend only with local development credentials. Production credentials must live in deployment secret stores or GitHub encrypted secrets.

## How the System Works

The Flutter app owns the desktop user experience: library, note detail, settings, onboarding, account, billing, model-provider screens, and platform adapters.

Platform engines live under `cross_platform/engines/`. The current Apple Silicon engine is `macos_mlx/`; Windows and Linux can add their own dedicated engines beside it when selected.

The backend owns hosted concerns:

- Google browser login and PKCE-protected app handoff.
- Short access tokens and rotating refresh tokens.
- Creem checkout, customer portal, webhook verification, and entitlement state.
- Hosted note understanding through configured model providers.

The product should remain local-friendly. If a feature needs the network, contributors should document what is sent, why it is required, how it fails offline, and where credentials are stored.

## Engineering Principles

- Keep shared product behavior in Flutter feature modules.
- Keep OS-specific APIs behind platform adapters.
- Keep server-only secrets out of Dart code.
- Keep backend routes explicit about auth, entitlement, and data movement.
- Add tests for state, parsing, auth, billing, and release-sensitive behavior.
- Update docs whenever setup, architecture, permissions, privacy, or distribution changes.

## Branches, Commits, PRs

- `main` should stay release-ready.
- Use focused branches such as `feat/<topic>`, `fix/<topic>`, `docs/<topic>`, or `chore/<topic>`.
- Prefer Conventional Commits: `feat: add note export`, `fix(auth): reject stale handoff`.
- Include screenshots or recordings for UI changes.
- Keep PRs focused. A UI change, backend auth change, and release workflow change usually belong in separate PRs.

## Tests

Frontend:

```bash
cd cross_platform
flutter analyze
flutter test
```

Backend:

```bash
cd backend
pytest
ruff check .
```

macOS MLX engine:

```bash
python -m pytest cross_platform/engines/macos_mlx/tests -q
```

Before submitting a PR, run the checks relevant to the files you touched. If you cannot run a required check, explain why in the PR.

## Release Process

Desktop releases are created from version tags:

```bash
git tag v0.2.0
git push origin v0.2.0
```

The release workflow builds:

- signed and notarized macOS DMG.
- Windows x64 zip.
- Linux x64 tarball.

The macOS job requires the Wistfare Developer ID certificate and Apple
notarization credentials in encrypted GitHub secrets. Windows Authenticode
signing and Linux package hardening are still future release-hardening work. Do
not commit certificates, private keys, app-specific passwords, provisioning
profiles with private team metadata, or generated installers.

## Reporting Issues

Use GitHub issues for bugs and feature requests. Do not upload private recordings, transcripts, credentials, payment data, or account tokens.
