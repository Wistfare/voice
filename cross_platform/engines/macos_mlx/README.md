# macOS MLX Engine

This is the Apple Silicon local engine for Wistfare Voice. It lives inside the Flutter desktop tree so the public repo has one frontend surface with platform-specific engines beside it.

The engine runs as a separate process and communicates with the app through newline-delimited JSON. It owns MLX model loading, streaming audio features, partial transcript events, final transcript events, and local cleanup support.

## Development

From the repository root:

```bash
python -m pytest cross_platform/engines/macos_mlx/tests -q
```

Install runtime dependencies in your local Python environment before running the real engine:

```bash
python -m pip install \
  "git+https://github.com/Blaizzy/mlx-audio.git" \
  soundfile numpy pytest
```

The end-to-end worker test is gated because it needs a model and microphone:

```bash
VOICE_E2E=1 python -m pytest cross_platform/engines/macos_mlx/tests/test_worker_protocol.py -s
```
