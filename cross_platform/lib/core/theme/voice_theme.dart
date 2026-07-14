import 'package:flutter/material.dart';

abstract final class VoiceColors {
  static const bg = Color(0xFFFAFAF9);
  static const document = Color(0xFFFFFFFF);
  static const pane = Color(0xFFF3F3F1);
  static const ink = Color(0xFF1E1E1C);
  static const ink2 = Color(0xFF6C6C66);
  static const ink3 = Color(0xFFA4A49C);
  static const line = Color(0xFFE9E8E3);
  static const line2 = Color(0xFFF0EFEB);
  static const accent = Color(0xFFE5483A);
  static const accent2 = Color(0xFFC73A2E);
  static const selection = Color(0x12E5483A);
  static const green = Color(0xFF1F7A45);
  static const greenSurface = Color(0xFFE7F2EA);
  static const amber = Color(0xFFF0A05A);
}

abstract final class VoiceText {
  static TextStyle inter(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = VoiceColors.ink,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle fraunces(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = VoiceColors.ink,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: 'Fraunces',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

ThemeData buildVoiceTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: VoiceColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: VoiceColors.accent,
      brightness: Brightness.light,
      surface: VoiceColors.document,
    ),
    fontFamily: 'Inter',
    splashFactory: NoSplash.splashFactory,
    hoverColor: Colors.transparent,
    focusColor: const Color(0x18E5483A),
    highlightColor: Colors.transparent,
    dividerColor: VoiceColors.line,
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(const Color(0x55A4A49C)),
      radius: const Radius.circular(8),
      thickness: WidgetStateProperty.all(5),
    ),
    tooltipTheme: TooltipThemeData(
      textStyle: VoiceText.inter(11, color: Colors.white),
      decoration: BoxDecoration(
        color: VoiceColors.ink.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(7),
      ),
    ),
  );
}

const emberGradient = SweepGradient(
  startAngle: -2.1,
  colors: [
    Color(0xFFF4A861),
    Color(0xFFEC6B4A),
    Color(0xFFE5483A),
    Color(0xFFF4A861),
  ],
  stops: [0, 0.42, 0.72, 1],
);
