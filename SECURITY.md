# Security Policy

## Supported Scope

Security reports may cover:

- Local audio or transcript exposure.
- Secrets accidentally committed to the repository.
- Unsafe handling of account, billing, or entitlement tokens.
- Insecure update, signing, notarization, or release behavior.
- Backend authentication, webhook, or authorization issues.
- Any path that sends user data somewhere unexpected.

## Reporting

Please do not open a public GitHub issue for vulnerabilities or sensitive data exposure.

Email: security@wistfare.com

Include:

- A short description.
- Steps to reproduce.
- Affected platform and version.
- Whether the issue exposes audio, transcripts, credentials, account data, or payment data.
- Any logs with secrets removed.

## Handling Secrets

Never commit:

- `.env` files.
- Apple app-specific passwords.
- App Store Connect API keys.
- Google OAuth secrets.
- Creem secrets or webhook signing secrets.
- Local SQLite databases.
- User recordings or transcripts.
- Signing certificates or private keys.

If a secret is committed, rotate it immediately and remove it from history before publishing.

## Privacy-Sensitive Data

Treat all recordings, transcripts, note metadata, logs, account IDs, entitlement data, and billing identifiers as sensitive. Contributors should use synthetic fixtures whenever possible.
