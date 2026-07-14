# Voice single-user release plan

## Product boundary

The first finished Voice product is one application with two operating modes:

- **Voice Local** is open source, has no account requirement, keeps notes and
  compatible inference on the device, and can call a user-owned
  OpenAI-compatible model server.
- **Voice Cloud Pro** is optional and paid. Google identifies the individual;
  the private backend owns entitlements and routes requests to hosted speech and
  understanding models.

Organizations, teams, shared workspaces, seats, role management, collaborative
notes, mobile apps, and an internal card form are outside this desktop release.
Features are enabled from runtime capability checks and platform rules.

## Architecture decision

Flutter remains the shared client. Native platform code is limited to the
capabilities Flutter cannot provide itself: global hotkeys, focused-app text
insertion, the system-level recording window, permissions, and engine loading.
Riverpod owns application orchestration; feature domain and data contracts do
not depend on widgets.

FastAPI is the private control plane. It fits the existing Python/ML tooling,
keeps Google, Creem, and hosted-model secrets server-side, and is appropriate
for the I/O-heavy authentication and routing layer. Rust would improve memory
safety and throughput for a CPU-bound service, but it would not make GPU model
inference faster and would add a second ML integration ecosystem now. A hot
audio gateway can be isolated and rewritten in Rust later if measurement shows
that Python scheduling is the bottleneck.

```mermaid
flowchart LR
  A["Open-source Flutter client"] --> B["Local ASR adapter"]
  A --> C["User OpenAI-compatible API"]
  A -->|"Google session + Cloud Pro"| D["Private FastAPI control plane"]
  D --> E["Creem"]
  D --> F["Hosted speech provider"]
  D --> G["In-house or managed understanding model"]
```

The `backend` directory is implemented beside the Flutter client. Production
deployments must use a real secret store, isolated infrastructure access, and
environment-specific configuration; those secrets and deployment state never
belong in git.

## Current implementation audit

| Area | Current state | Required before release |
| --- | --- | --- |
| Shared visual application | Implemented and tested | Accessibility, localization, empty/error states, responsive QA |
| macOS recording overlay | Real system-level `NSPanel`; simulation can drive it | Connect real audio levels, partial text, hotkey lifecycle, multi-display QA |
| Windows/Linux overlay | Platform contract exists | Native always-on-top hosts and global activation adapters |
| Local transcription | Capability model and macOS MLX engine exist under `engines/macos_mlx` | Wire the Flutter recording pipeline to packaged platform engines; model download/resume/verification |
| Notes | Domain model is correct; UI uses sample data | SQLite repository, migrations, search index, audio retention, crash-safe writes |
| Note understanding | Local/custom and hosted adapters, validation, coordinator implemented | Invoke coordinator after real transcription; queue/retry UI; corpus quality benchmark |
| Google account | Client/server PKCE handoff implemented | Google production credentials, claimed HTTPS app links, consent-screen verification |
| Billing | UI, checkout, portal, webhook entitlement code implemented | Creem products/secrets, test purchases, cancellation/refund/dispute fixtures |
| Backend data | Async SQL models; SQLite development and PostgreSQL URL support | Alembic migrations, production PostgreSQL, backups, retention/deletion jobs |
| Distribution | Branded icons; macOS DMG; Windows and Linux packaging scripts | Code signing/notarization, update feed, reproducible CI artifacts, SBOM |

## Release sequence

### P0 — dependable local loop

1. Replace sample notes with a SQLite repository and migrations.
2. Wire microphone capture → streaming local ASR → final transcript → note write.
3. Drive the system overlay from real normalized audio levels and partial words.
4. Package the supported local model with resumable, checksummed download and a
   clear unsupported-device fallback.
5. Add export, delete, retention, corruption recovery, and offline regression
   tests. Local mode must pass with the network physically disabled.

### P1 — optional intelligence

1. Call `NoteUnderstandingCoordinator` after the transcript is safely stored.
2. Benchmark candidate models on a consented Voice corpus for title accuracy,
   summary faithfulness, paragraph quality, JSON validity, latency, and cost.
3. Do not make Liquid or any other small model the default based on demos. Pick
   the smallest model that passes the acceptance set; retain the provider
   interface so the model can change without a client release.
4. Surface retry, provider, model, generation time, and failure state without
   replacing the raw transcript.

### P2 — paid hosted loop

1. Deploy the backend with PostgreSQL, migrations, HTTPS, rate limits, structured
   logs, metrics, tracing, alerting, and managed secrets.
2. Complete Google OAuth verification and test cold-start and already-running
   app handoffs on every installer.
3. Configure Creem test products, replay signed webhook fixtures, then run the
   full purchase/renew/past-due/cancel/refund/dispute matrix.
4. Add hosted audio upload with size/type validation, encrypted object storage,
   deletion policy, asynchronous jobs, idempotency keys, and cancellation.
5. Enforce entitlement and per-user usage limits on the server, never from a
   client flag.

### P3 — platform and release hardening

1. Complete Windows/Linux native adapters and test Wayland/X11 and supported
   Windows versions separately.
2. Sign and notarize macOS, Authenticode-sign Windows, and publish signed Linux
   packages with declared libsecret dependencies.
3. Add staged updates, rollback, privacy policy, threat model, dependency/SBOM
   scanning, crash reporting with opt-in/redaction, and a vulnerability process.

## Performance and optimization work not yet closed

Targets must be measured on a low, middle, and high supported device, not only a
development Mac:

- overlay visible within 100 ms of the activation event;
- first useful partial transcript within 500 ms after speech begins;
- final local transcript within 1 second after release for a short utterance;
- library remains responsive at 10,000 notes through pagination and indexed
  full-text search;
- no audio/network buffer grows without a fixed upper bound;
- idle mode releases the microphone, GPU model, timers, and high-frequency UI
  animation when configured to do so.

Known work:

- isolate audio encoding and large JSON parsing from the Flutter UI isolate;
- use bounded audio rings and backpressure between capture, ASR, and upload;
- load local models once per session, measure warm/cold memory, and unload under
  memory pressure rather than per utterance;
- debounce partial-text layout and waveform repainting to display cadence;
- virtualize/paginate the note list and index title/transcript separately;
- reuse HTTP clients, stream uploads, cap retries with jitter, propagate
  cancellation, and make every cloud job idempotent;
- queue hosted GPU work with concurrency limits and model warm pools;
- investigate the current macOS release warning where the `objective_c` package
  emits different framework names per architecture before universal release.

## Security and privacy work not yet closed

Already present: exact return-URI allowlisting, OAuth state and nonce, PKCE-bound
one-time handoff codes, short access tokens, rotating refresh tokens, OS secure
storage, server-only Creem/model secrets, raw-body webhook HMAC, webhook
idempotency, and server-derived entitlements.

Still required:

- formal threat model and independent review of auth, updater, plugin/model URL,
  audio upload, and native accessibility permissions;
- rate limiting by IP/account/route, login abuse controls, request body limits,
  database least privilege, and audit trails for entitlement changes;
- Alembic migrations and transactional tests under concurrent webhook delivery;
- refresh-token family reuse detection and global session revocation;
- encryption and deletion SLAs for hosted audio/transcripts, user export/delete,
  backup expiry, and log redaction verified in tests;
- dependency pinning/renovation, secret scanning, SAST, signed builds, provenance,
  and an open-source `SECURITY.md` disclosure channel;
- prevent arbitrary backend fetches: hosted model URLs remain administrator
  configuration, while user-supplied URLs are called only by that user's client.

## Release gate

Ship only when the local loop works without an account or network, unsupported
features are honestly disabled, a purchased entitlement can be granted and
revoked only through verified server events, all installers return from browser
login, and crash/performance/security test matrices pass on supported platforms.
