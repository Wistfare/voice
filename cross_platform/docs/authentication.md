# Google login and app handoff

Offline Voice never requires an account. Google login exists only to identify a
person to the private Voice backend for Cloud Pro and billing.

1. The app generates random state and a PKCE verifier/challenge.
2. `POST /v1/auth/desktop/start` returns a Google system-browser URL.
3. Google redirects to the backend HTTPS callback. The backend validates state,
   audience, issuer, nonce, and verified email.
4. The backend redirects to `voice://auth/callback` with a 90-second one-time
   code and the original app state.
5. Voice checks state and exchanges the code plus its PKCE verifier.
6. The returned short access token and rotating refresh token are stored using
   the OS credential service (Keychain, Windows credential protection, or the
   Linux Secret Service).

The custom URI never contains a Google token or a Voice bearer token. macOS
declares the scheme in its bundle metadata; the Windows installer registers and
removes the protocol; Linux declares `x-scheme-handler/voice`.

For production, prefer a claimed HTTPS universal/app link where platform and
store packaging make it practical, retain PKCE, and keep the custom scheme as a
desktop fallback. The backend accepts only exact allowlisted return URIs.
