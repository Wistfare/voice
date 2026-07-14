# Offline and Privacy Model

Wistfare Voice is local-friendly by design. Hosted features can exist, but they must be explicit, optional, and documented.

## Local Desktop Flow

The desktop client should be able to support a local loop on platforms with a local engine:

1. The user starts a recording session.
2. The Flutter app records audio through a platform adapter.
3. The platform engine transcribes locally.
4. The app saves or displays the resulting note.
5. Optional hosted features run only when configured or selected.

For Apple Silicon Macs, the local engine is `cross_platform/engines/macos_mlx/`. Windows and Linux engines will live beside it when selected.

## What Stays Local

Local data can include:

- Microphone audio during recording.
- Saved recordings, when enabled.
- Transcripts and note metadata.
- App settings.
- Local engine logs.
- Local model caches.

These files are user data. Contributors should treat them as sensitive even when they appear in development fixtures or logs.

## Optional Network Features

Network-backed features must be opt-in or clearly tied to an account/subscription surface.

Examples:

- Hosted login and subscription status.
- Creem checkout and customer portal links.
- Hosted note understanding through the backend.
- User-configured OpenAI-compatible endpoints in the Flutter client.
- GitHub release checks.

A network feature should document:

- What data is sent.
- Which service receives it.
- Whether the feature is required or optional.
- How it behaves offline.
- Where credentials or tokens are stored.

## Backend Boundary

The backend may process account, entitlement, billing, and hosted-model requests. That does not change the local-friendly contract of the desktop client.

Public client code should continue to support:

- Local exploration without production backend credentials.
- Clear offline degradation for cloud-only extras.
- No server-side secrets in Dart code.

## Logs and Diagnostics

When asking for bug reports:

- Ask users to remove private text.
- Do not request recordings unless absolutely necessary.
- Never ask users to post secrets, account tokens, payment identifiers, or private transcripts.

## Privacy Review Checklist

Before merging a feature, answer:

- Does it send audio, text, logs, account data, payment data, or identifiers anywhere?
- Is the network destination obvious to the user?
- Does the feature work offline, or does it fail clearly?
- Are tokens stored in the OS credential store or another appropriate secure store?
- Are retention and deletion behaviors clear?
- Are tests or mocks available without real user data?
