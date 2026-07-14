# Recording overlay fidelity contract

The Flutter overlay reproduces the `Voice — Recording` frame in `voice.pen` and
is now the maintained overlay implementation.

## Geometry and color

- The overlay window occupies the bottom 45% of the display, capped at 420 px.
- Its coordinate system scales horizontally from the 1440 px Pencil frame.
- All three radial gradients are centered at the bottom edge.
- Wide glow: design width 1200, radius ratio 0.66, `#F0A05A40`.
- Middle glow: design width 800, radius ratio 0.55, `#EC6B4A4D`.
- Hot glow: design width 480, radius ratio 0.62, `#E5483A45`.
- Gradient radius is capped 12 px before the overlay’s top edge, preventing a
  visible clipping line at high microphone levels.

## Motion

- Normalized microphone levels arrive from the platform audio adapter at about
  20 Hz and repaint only the isolated overlay boundary.
- Glow response uses 90 ms attack and 450 ms decay.
- Audio changes gradient radius only. Gradient widget geometry never scales.
- The caret alternates between 100% and 15% opacity every 550 ms with a 180 ms
  ease-in-out transition.
- The newest two transcript words fade as a pair over 300 ms.
- Overlay entrance is a 250 ms fade; dismissal is a 350 ms fade.

## Typography and interaction

- Caption: Fraunces Medium, 34 px, -0.5 tracking, Voice accent red.
- Words use 12 px spacing; the caret sits 13 px after the transcript.
- Caret dimensions are 2.5 × 32 px with a 1 px corner radius.
- The complete overlay is pointer-transparent. The desktop host window must be
  non-activating, present on all spaces, and ignore mouse events.

On macOS the Flutter renderer is hosted in a separate transparent,
non-activating `NSPanel` at status-bar level. It spans the bottom of the active
display, joins every Space, works above full-screen apps, never becomes key, and
ignores mouse events. The main application window only sends show, update, and
hide events through the recording-overlay host contract.

The prototype keeps the mock caption, `margin changes`, and provides simulated
voice levels to verify the glow. Production sets `previewAnimation: false` and
feeds `audioLevel` plus `partialTranscript` from the recording-session provider;
only the newest two transcript words render.
