# Voice control plane

This FastAPI service is the hosted half of Voice. The Flutter client remains
usable offline, while this service handles Google identity brokerage, hosted
entitlements, Creem integration, and hosted model routing. The code can live in
the public repository, but real credentials, deployment state, local databases,
webhook secrets, and hosted model keys must stay out of git.

## What is implemented

- Google OpenID Connect in the system browser.
- A short-lived, single-use app handoff protected by client-generated PKCE.
- Fifteen-minute access tokens and rotating, revocable refresh tokens.
- Persistent SQL storage (SQLite for development; PostgreSQL through
  `VOICE_DATABASE_URL` for production).
- Creem checkout and customer portal creation entirely on the server.
- Raw-body HMAC verification and idempotent Creem webhook receipts.
- Subscription access granted by `subscription.paid`, not by a browser return.
- Hosted note understanding through Gemini's Interactions API with structured
  output, or through an OpenAI-compatible server with strict validation.

## Run locally

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -e '.[dev]'
cp .env.example .env
uvicorn app.main:app --reload
```

Register this exact Google Web OAuth redirect URI:

```text
http://127.0.0.1:8000/v1/auth/google/callback
```

For production, set an HTTPS `VOICE_PUBLIC_BASE_URL`, use PostgreSQL, generate a
random `VOICE_JWT_SECRET`, and register the resulting HTTPS callback. The app
return allowlist should contain only URI handlers owned by Voice. Rate limits,
request-size limits, TLS, audit logs, backups, and secret rotation belong at the
deployment boundary and are required before a public launch.

## Browser handoff

1. The app generates `state`, a PKCE verifier, and its S256 challenge.
2. `POST /v1/auth/desktop/start` returns a Google authorization URL.
3. Google returns to the HTTPS backend, where the ID token, audience, issuer,
   nonce, and verified email are checked.
4. The backend redirects to `voice://auth/callback` with a 90-second one-time
   Voice code. No Google or Voice bearer token is placed in the URL.
5. The app verifies `state` and exchanges the code plus its verifier.

## Billing contract

The Flutter client uses:

- `GET /v1/billing`
- `POST /v1/billing/checkout` with `{ "plan_id": "voice_pro_monthly" }`
- `POST /v1/billing/portal`

Creem calls `POST /v1/billing/webhook`. Configure the raw webhook secret and
both product IDs. Checkout metadata contains the authenticated internal user ID;
webhooks without that binding are recorded but never grant access.

## Model contract

`POST /v1/understanding/notes` is the paid hosted path. The production default is
the stable `gemini-3.1-flash-lite` model via `VOICE_GEMINI_*`; it is a good fit
for inexpensive title, formatting, summary, topic, and action extraction. Set
`VOICE_MODEL_PROVIDER=openai_compatible` to use a trusted alternative through
`VOICE_MODEL_*`. The open-source client also implements the compatible contract
directly for a user-owned Ollama endpoint, so local understanding never needs to
transit this backend.
