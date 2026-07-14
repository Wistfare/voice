import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:voice/core/theme/voice_theme.dart';

/// Design constants shared with `voice.pen` and the original Swift overlay.
/// Keeping them named makes visual regression review straightforward.
abstract final class RecordingOverlaySpec {
  static const designWidth = 1440.0;
  static const maxHeight = 420.0;
  static const screenHeightFraction = 0.45;
  static const captionBottomAtDesignWidth = 64.0;
  static const captionWordSpacing = 12.0;
  static const captionCaretSpacing = 13.0;
  static const captionFontSize = 34.0;
  static const caretWidth = 2.5;
  static const caretHeight = 32.0;
  static const attackSeconds = 0.09;
  static const decaySeconds = 0.45;
  static const caretPeriod = Duration(milliseconds: 550);

  static const wide = _GlowSpec(
    designWidth: 1200,
    widthRatio: 0.66,
    color: Color(0x40F0A05A),
  );
  static const middle = _GlowSpec(
    designWidth: 800,
    widthRatio: 0.55,
    color: Color(0x4DEC6B4A),
  );
  static const hot = _GlowSpec(
    designWidth: 480,
    widthRatio: 0.62,
    color: Color(0x45E5483A),
  );
}

class RecordingOverlay extends StatefulWidget {
  const RecordingOverlay({
    this.audioLevel,
    this.partialTranscript = '',
    this.previewAnimation = true,
    super.key,
  });

  /// Normalized microphone level. The native audio adapter will provide this
  /// at ~20 Hz; the painter smooths it independently at display refresh rate.
  final double? audioLevel;
  final String partialTranscript;

  /// Supplies voice-like levels in the visual prototype while keeping the
  /// exact mock caption. Production recording sets this false and provides
  /// the two fields above.
  final bool previewAnimation;

  @override
  State<RecordingOverlay> createState() => _RecordingOverlayState();
}

class _RecordingOverlayState extends State<RecordingOverlay>
    with SingleTickerProviderStateMixin {
  static const _previewWords = ['margin', 'changes'];

  late final AnimationController _displayLink;
  final Stopwatch _clock = Stopwatch();
  Timer? _caretTimer;
  int _previousMicros = 0;
  double _smoothLevel = 0.05;
  bool _caretOn = true;

  @override
  void initState() {
    super.initState();
    _clock.start();
    _displayLink =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..addListener(_tick)
          ..repeat();
    _caretTimer = Timer.periodic(RecordingOverlaySpec.caretPeriod, (_) {
      if (mounted) setState(() => _caretOn = !_caretOn);
    });
  }

  @override
  void dispose() {
    _caretTimer?.cancel();
    _displayLink
      ..removeListener(_tick)
      ..dispose();
    _clock.stop();
    super.dispose();
  }

  void _tick() {
    final micros = _clock.elapsedMicroseconds;
    final elapsed = micros / Duration.microsecondsPerSecond;
    final dt = _previousMicros == 0
        ? 1 / 60
        : ((micros - _previousMicros) / Duration.microsecondsPerSecond).clamp(
            0.0,
            0.1,
          );
    _previousMicros = micros;

    final target = widget.previewAnimation
        ? _previewLevel(elapsed)
        : (widget.audioLevel ?? 0.05).clamp(0.05, 1.0);
    final timeConstant = target > _smoothLevel
        ? RecordingOverlaySpec.attackSeconds
        : RecordingOverlaySpec.decaySeconds;
    final smoothing = 1 - math.exp(-dt / timeConstant);
    final next = _smoothLevel + (target - _smoothLevel) * smoothing;
    if ((next - _smoothLevel).abs() < 0.0001 || !mounted) return;
    setState(() => _smoothLevel = next);
  }

  double _previewLevel(double seconds) {
    final speech =
        0.36 +
        0.22 * math.sin(seconds * 5.7) +
        0.13 * math.sin(seconds * 12.9) +
        0.07 * math.sin(seconds * 23.3);
    final phraseEnvelope = math.sin(seconds * 1.45) > -0.58 ? 1.0 : 0.22;
    return (speech * phraseEnvelope).clamp(0.05, 0.92);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final scale = width / RecordingOverlaySpec.designWidth;
            return Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RecordingGlowPainter(level: _smoothLevel),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    bottom:
                        RecordingOverlaySpec.captionBottomAtDesignWidth * scale,
                  ),
                  child: _caption(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _caption() {
    final words = _tailWords;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < words.length; i++) ...[
          if (i > 0)
            const SizedBox(width: RecordingOverlaySpec.captionWordSpacing),
          _AnimatedTranscriptWord(slot: i, word: words[i]),
        ],
        const SizedBox(width: RecordingOverlaySpec.captionCaretSpacing),
        AnimatedOpacity(
          opacity: _caretOn ? 1 : 0.15,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          child: Container(
            width: RecordingOverlaySpec.caretWidth,
            height: RecordingOverlaySpec.caretHeight,
            decoration: BoxDecoration(
              color: VoiceColors.accent,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ],
    );
  }

  List<String> get _tailWords {
    final all = widget.previewAnimation
        ? _previewWords
        : widget.partialTranscript
              .trim()
              .split(RegExp(r'\s+'))
              .where((word) => word.isNotEmpty)
              .toList();
    return all.length <= 2 ? all : all.sublist(all.length - 2);
  }
}

class _AnimatedTranscriptWord extends StatelessWidget {
  const _AnimatedTranscriptWord({required this.slot, required this.word});

  final int slot;
  final String word;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeInOut,
        switchOutCurve: Curves.easeInOut,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            alignment: Alignment.center,
            children: [...previousChildren, ?currentChild],
          );
        },
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: Text(
          word,
          key: ValueKey('$slot:$word'),
          style: VoiceText.fraunces(
            RecordingOverlaySpec.captionFontSize,
            color: VoiceColors.accent,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }
}

class _RecordingGlowPainter extends CustomPainter {
  const _RecordingGlowPainter({required this.level});

  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / RecordingOverlaySpec.designWidth;
    final boost = 0.82 + 0.5 * level;
    _paintGlow(
      canvas,
      size,
      RecordingOverlaySpec.wide,
      scale: scale,
      boost: boost,
    );
    _paintGlow(
      canvas,
      size,
      RecordingOverlaySpec.middle,
      scale: scale,
      boost: boost,
    );
    _paintGlow(
      canvas,
      size,
      RecordingOverlaySpec.hot,
      scale: scale,
      boost: 0.78 + 0.62 * level,
    );
  }

  void _paintGlow(
    Canvas canvas,
    Size size,
    _GlowSpec glow, {
    required double scale,
    required double boost,
  }) {
    final radius = math.min(
      glow.designWidth * scale * glow.widthRatio / 2 * boost,
      size.height - 12,
    );
    if (radius <= 0) return;
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width / 2, size.height),
        radius,
        [glow.color, glow.color.withValues(alpha: 0)],
        const [0, 1],
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _RecordingGlowPainter oldDelegate) {
    return (oldDelegate.level - level).abs() > 0.0001;
  }
}

class _GlowSpec {
  const _GlowSpec({
    required this.designWidth,
    required this.widthRatio,
    required this.color,
  });

  final double designWidth;
  final double widthRatio;
  final Color color;
}
