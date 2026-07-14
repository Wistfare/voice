## What

<!-- One paragraph: what does this PR change from the user's, frontend's, backend's, or engine's point of view? -->

## Why

<!-- Link the issue (`Fixes #123`) or explain the motivation. -->

## How was it verified?

- [ ] Frontend: `cd cross_platform && flutter analyze && flutter test` passes
- [ ] Backend: `cd backend && pytest && ruff check .` passes
- [ ] macOS MLX engine: `python -m pytest cross_platform/engines/macos_mlx/tests -q` passes
- [ ] UI changes: screenshot / recording attached, matches `voice.pen`

## Notes for reviewers

<!-- Anything tricky, intentionally deferred, or worth a close look. -->
