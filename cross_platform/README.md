# Voice cross-platform prototype

This Flutter project is the maintained Wistfare Voice desktop client. It owns
the shared product UI and coordinates platform-specific engines for macOS,
Windows, and Linux.

## What is implemented

- The single-user library, note detail, playback, settings, and onboarding UI.
- Feature-first clean boundaries with Riverpod for application state.
- A note model with local or remote audio references and separate LLM-generated
  analysis metadata (title, summary, paragraphs, topics, action items, status,
  model, and timestamp).
- Runtime capability flags so local recording and engine controls can be
  enabled only on supported devices.
- A macOS system-level recording overlay hosted by a transparent,
  non-activating `NSPanel`; it is not part of the application window.
- A single-user Billing area with plans, subscription status, usage, invoices,
  Creem checkout handoff, customer-portal access, and return notifications.
- Optional Google browser login with a one-time PKCE-protected app handoff;
  tokens are held in the operating-system credential store.
- User-configurable OpenAI-compatible note understanding for Ollama or another
  local/remote endpoint, plus a subscription-backed Voice Cloud provider.
- Windows, Linux, and macOS Flutter desktop targets. Mobile targets are postponed.
- `engines/macos_mlx`, the Apple Silicon MLX local engine moved under the
  Flutter project tree.

The notes and audio in this prototype are sample data. Microphone capture,
engine orchestration, and local note persistence are still integration work.
Authentication, billing, and model calls have working repository boundaries and
the private service implementation lives in `../backend`; live Google/Creem
credentials and product IDs remain deployment configuration.

## Structure

```text
lib/
  core/                    # shared theme and device capabilities
  features/
    app/application/       # Riverpod application state
    auth/                   # Google handoff, secure session, account UI
    billing/               # billing domain, Creem adapter, state, and UI
    library/domain/        # VoiceNote and analysis model
    library/presentation/  # library and note detail UI
    onboarding/presentation/
    recording/domain/      # platform-neutral overlay contract
    recording/data/        # platform channel implementation
    settings/presentation/
    understanding/         # OpenAI-compatible local/cloud note analysis
  shared/presentation/     # reusable visual components
engines/
  macos_mlx/               # Apple Silicon local engine, Python + MLX
```

Platform-specific code is kept at the edge. The macOS `NSPanel` host lives in
`macos/Runner/MainFlutterWindow.swift`; the Flutter overlay entry point lives in
`lib/overlay_main.dart`. Other platforms can implement the same overlay-host
contract with their native always-on-top window APIs.

## Run and verify

```sh
flutter pub get
flutter run -d macos
flutter analyze
flutter test
flutter build macos --debug
```

Connect the private backend for Google login, Cloud Pro, and hosted models:

```sh
flutter run -d macos --dart-define=VOICE_API_BASE_URL=https://api.voice.wistfare.com
```

Use the waveform control in the app header to show or hide the recording-overlay
preview. The preview keeps the exact mock caption, `margin changes`, and animates
the glow with simulated microphone levels. A real recording session sends the
current normalized audio level and partial transcript; only its newest two words
are displayed.

See [docs/recording-overlay.md](docs/recording-overlay.md) for the visual and
[docs/billing-creem.md](docs/billing-creem.md) for the secure Creem handoff
and server contract, [docs/authentication.md](docs/authentication.md) for Google
login, [docs/model-providers.md](docs/model-providers.md) for local understanding,
and [docs/distribution.md](docs/distribution.md) for icon and installer workflows.
