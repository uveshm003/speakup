import 'package:flutter/material.dart';

/// The type scale. Two families, bundled in `assets/fonts/`, so the app never fetches fonts.
///
/// **Literata** (`display*` and `headline*`) is for words people say or have said: prompts, talking points,
/// transcripts. **Hanken Grotesk** (`title*`, `body*` and `label*`) is for the app talking about them.
abstract final class AppTextStyles {
  AppTextStyles._();

  static const String spoken = 'Literata';
  static const String app = 'Hanken Grotesk';

  /// Digits of one width, so a clock does not shake.
  static const List<FontFeature> figures = <FontFeature>[FontFeature.tabularFigures()];

  static TextTheme textTheme({required Color ink, required Color inkSoft}) {
    TextStyle words(double size, double height, [double spacing = 0]) => TextStyle(
      fontFamily: spoken,
      fontSize: size,
      fontWeight: FontWeight.w500,
      height: height,
      letterSpacing: spacing,
      color: ink,
      // Literata is drawn finer for large sizes and sturdier for small ones.
      fontVariations: <FontVariation>[FontVariation.opticalSize(size.clamp(7, 72))],
    );
    TextStyle label(double size, FontWeight weight, double height, Color color, [double spacing = 0]) =>
        TextStyle(fontFamily: app, fontSize: size, fontWeight: weight, height: height, letterSpacing: spacing, color: color);

    return TextTheme(
      displayLarge: words(60, 1.12, -0.9),
      displayMedium: words(35, 1.2, -0.4),
      displaySmall: words(30, 1.24, -0.3),
      headlineLarge: words(27, 1.28, -0.2),
      headlineMedium: words(21, 1.35),
      headlineSmall: words(19, 1.42),
      titleLarge: label(26, FontWeight.w700, 1.2, ink, -0.4),
      titleMedium: label(17, FontWeight.w700, 1.35, ink),
      titleSmall: label(16, FontWeight.w600, 1.35, ink),
      bodyLarge: label(17, FontWeight.w400, 1.5, ink),
      bodyMedium: label(16, FontWeight.w400, 1.5, ink),
      bodySmall: label(15, FontWeight.w400, 1.45, inkSoft),
      labelLarge: label(17, FontWeight.w700, 1.25, ink),
      labelMedium: label(16, FontWeight.w500, 1.3, inkSoft),
      labelSmall: label(14, FontWeight.w600, 1.3, inkSoft),
    );
  }
}
