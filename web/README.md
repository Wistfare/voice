# Voice Web

The Next.js web surface for Voice at `voice.wistfare.com`.

## Current routes

- `/` presents the desktop product and links to the public source repository.
- `/auth/complete` completes the browser-to-desktop PKCE handoff. The backend places the one-time code in the URL fragment so it is not sent in HTTP requests or server logs. The page immediately removes the fragment and opens the allowlisted `voice://auth/callback` deep link.
- `/portal` is the authenticated account portal for subscriptions, invoices, and cloud usage. The desktop app creates a short-lived, single-use web handoff; the portal exchanges it without putting bearer tokens in the URL.
- `/checkout/success` confirms that checkout has returned to Voice while entitlement remains controlled by the verified billing webhook.

## Development

```bash
npm install
npm run dev
```

Open `http://localhost:3000`.

## Verification

```bash
npm run lint
npm run build
```

## Production

`Dockerfile` builds Next.js in standalone mode. The GitLab pipeline verifies the app, publishes an immutable image, deploys it with a health check and rollback, and `deploy/docker-compose.prod.yml` runs that non-root container on the shared `voice-edge` network for Caddy to proxy.
