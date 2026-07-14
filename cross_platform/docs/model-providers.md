# Note understanding providers

Transcription and note understanding are separate stages. A transcript is saved
first; then the selected provider generates a title, optional summary, semantic
paragraphs, topics, and action items. If analysis is unavailable, Voice shows a
short transcript fallback only until analysis can run.

## Local or custom API

Settings → Models accepts an OpenAI-compatible base URL and model. Ollama's
default endpoint is:

```text
http://127.0.0.1:11434/v1
```

Voice discovers models through `GET /v1/models` and analyzes with
`POST /v1/chat/completions`. It first requests a JSON Schema response and falls
back to JSON mode for older compatible servers; every response is validated
before it becomes note metadata. An optional API key is stored in the operating
system credential store.

Plain HTTP is appropriate only for loopback/local servers. Use HTTPS for a
server on another device or on the internet. Voice will never copy a user-owned
API key to the Voice backend.

## Voice Cloud

The hosted provider calls the authenticated private backend and requires a
server-confirmed Cloud Pro entitlement. The backend can point at an in-house
small model or a managed compatible provider without changing the Flutter app.
Model credentials and routing remain private server configuration.

