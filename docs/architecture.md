# Architecture

Wistfare Voice is organized around a Flutter desktop client, platform-specific local engines, and a FastAPI backend for optional hosted features.

## System Surfaces

```text
cross_platform/
  Flutter desktop app
  macOS, Windows, and Linux UI shells
  platform adapters for recording, overlay, storage, auth, and packaging
  engines/
    macos_mlx/      Apple Silicon local speech engine
    windows_*/      future Windows engine
    linux_*/        future Linux engine

backend/
  Google auth handoff
  billing and entitlement state
  hosted note understanding
  webhook handling
```

The retired Swift app has been removed from the maintained source tree. The Apple Silicon MLX engine remains maintained, but it now lives under the Flutter project because it is one platform-specific engine behind the cross-platform client.

## Flutter Desktop Client

`cross_platform/` owns the product experience:

- Library, note detail, settings, onboarding, account, billing, and model-provider UI.
- Riverpod application state.
- Platform-neutral domain models.
- Platform adapters for recording, overlay, secure storage, URI handling, and packaging.
- Desktop build targets for macOS, Windows, and Linux.

Shared behavior should stay in Dart feature modules. Operating-system calls should stay behind platform adapters so each desktop target can implement native capabilities without leaking those APIs through the product layer.

## Platform Engines

Local speech engines live under `cross_platform/engines/`.

Current engine:

- `macos_mlx/`: Python + MLX engine for Apple Silicon Macs.

Planned engine slots:

- Windows-specific engine directory.
- Linux-specific engine directory.

The Flutter app should choose an engine through a capability layer. Engine code is allowed to be platform-specific; the app-facing contract should remain stable enough that the UI does not know which engine implementation is running.

## macOS MLX Engine

`cross_platform/engines/macos_mlx/` owns Apple Silicon local speech processing.

Responsibilities:

- Normalize input audio.
- Compute streaming audio features.
- Run local ASR through MLX.
- Emit partial and final transcript events.
- Support local cleanup and reprocessing where available.

The engine is a separate process so model ownership, crashes, and heavy compute stay isolated from the Flutter UI process.

## Backend

`backend/` owns hosted concerns:

- Google browser login and PKCE-protected desktop handoff.
- Short-lived access tokens and rotating refresh tokens.
- Creem checkout, customer portal, webhook verification, and entitlement updates.
- Hosted note understanding through configured providers.

The backend is optional for local exploration of the frontend. Production secrets, `.env` files, local databases, webhook secrets, OAuth secrets, model-provider credentials, and customer data do not belong in git.

## Data Boundaries

Contributors should describe data movement explicitly:

- Audio and transcripts should remain local unless a user chooses a hosted feature.
- Client-side tokens belong in OS credential storage.
- Server-side payment, OAuth, and model-provider secrets belong only in the backend environment.
- Logs must not contain private recordings, transcripts, credentials, or payment identifiers.

## Release Artifacts

GitHub Releases publish desktop artifacts built from `cross_platform/`:

- macOS DMG.
- Windows x64 zip.
- Linux x64 tarball.

Mobile artifacts are not part of the current release scope.

## Contributor Checklist

When changing architecture-sensitive code, document:

- Which process owns the new behavior.
- Which platforms it affects.
- Whether it works offline.
- Whether it moves audio, text, logs, account data, or payment data.
- Which tests validate the behavior.
- Which release/distribution surfaces are affected.
