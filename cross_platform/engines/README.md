# Platform Engines

This directory contains local engine implementations used by the Flutter desktop app.

Current engine:

- `macos_mlx/`: Apple Silicon macOS engine using Python and MLX.

Expected future shape:

- A Windows-specific engine directory.
- A Linux-specific engine directory.

The Flutter app should choose an engine through platform capability checks. Engine implementations can use platform-native runtimes, but the app-facing contract should stay stable.
