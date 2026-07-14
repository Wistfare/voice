# Wistfare Voice

**Private, desktop-first voice notes and dictation.** Wistfare Voice is now a Flutter desktop application with platform-specific local engines and a companion FastAPI control plane for optional hosted features. The retired Swift/macOS native app is no longer maintained in this repository.

[![CI](https://github.com/Wistfare/voice/actions/workflows/ci.yml/badge.svg)](https://github.com/Wistfare/voice/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Wistfare/voice?include_prereleases)](https://github.com/Wistfare/voice/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%20·%20Windows%20·%20Linux-black)

## Repository Scope

- `cross_platform/`: Flutter desktop frontend for macOS, Windows, and Linux.
- `cross_platform/engines/macos_mlx/`: Apple Silicon local engine using Python and MLX.
- `backend/`: FastAPI control plane for auth, billing, entitlements, and hosted note understanding.
- `.github/`: CI, release workflows, issue templates, and PR template.
- `docs/`: contributor-facing architecture, privacy, and distribution notes.
- `voice.pen`: design source for product screens.

Mobile targets are intentionally out of scope for now. Android and iOS will return only after the responsive mobile product experience is designed and implemented.

## Current Product Shape

- Desktop app shell, library, note detail, settings, onboarding, billing, auth, and model-provider UI.
- Platform-specific desktop adapters for overlay/recording capability work.
- Optional Google browser login through the backend with PKCE-protected handoff.
- Optional subscription and hosted model features through the backend.
- Apple Silicon local speech engine under the Flutter project tree.
- User-configurable OpenAI-compatible note understanding for local or remote endpoints.
- Desktop packaging scripts for macOS DMG, Windows installer, and Linux tarball.

The frontend can be explored without production backend credentials. Hosted login, billing, and cloud model calls require backend configuration.

## Run the Frontend

```bash
git clone git@github.com:Wistfare/voice.git
cd voice/cross_platform

flutter pub get
flutter run -d macos
```

Useful checks:

```bash
flutter analyze
flutter test
flutter build macos --debug
```

On Windows and Linux, use the matching Flutter desktop device:

```bash
flutter run -d windows
flutter run -d linux
```

## Run the Backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

The backend is where Google, Creem, hosted-model credentials, webhook secrets, and production deployment settings belong. Never commit real `.env` files, local databases, tokens, or signing credentials.

## Documentation

- [Architecture](docs/architecture.md)
- [Offline and privacy model](docs/offline-and-privacy.md)
- [Distribution](docs/distribution.md)
- [Contributing](CONTRIBUTING.md)
- [Security](SECURITY.md)
- [Support](SUPPORT.md)

Flutter-specific docs live in [cross_platform/docs](cross_platform/docs).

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

Apple Silicon engine:

```bash
python -m pytest cross_platform/engines/macos_mlx/tests -q
```

## Releases

GitHub Actions builds desktop artifacts from version tags:

- signed and notarized macOS DMG from `cross_platform/`.
- Windows x64 zip from `cross_platform/`.
- Linux x64 tarball from `cross_platform/`.

Standard GitHub-hosted runners are used so the public repository can build without Actions minute charges. Do not switch to larger runners unless the organization explicitly accepts the billing impact.

## License

[MIT](LICENSE) © 2026 Wistfare.
