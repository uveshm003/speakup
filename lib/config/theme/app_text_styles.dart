import 'package:flutter/material.dart';

/// The type scale. One family, bundled in `assets/fonts/`, so the app never fetches fonts.
///
/// Atkinson Hyperlegible Next is drawn so that similar letters (I l 1, O 0) stay apart, which suits
/// people reading prompts aloud in a language they are still learning.
abstract final class AppTextStyles {
  AppTextStyles._();

  static const String family = 'Atkinson Hyperlegible Next';

  static TextTheme textTheme({required Color ink, required Color inkSoft}) {
    TextStyle style(double size, FontWeight weight, double height, Color color, [double spacing = 0]) {
      return TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, height: height, letterSpacing: spacing, color: color);
    }

    return TextTheme(
      displayLarge: style(72, FontWeight.w700, 1.0, ink, -1.5),
      displayMedium: style(40, FontWeight.w700, 1.1, ink, -0.6),
      displaySmall: style(32, FontWeight.w700, 1.15, ink, -0.4),
      headlineLarge: style(28, FontWeight.w700, 1.2, ink, -0.3),
      headlineMedium: style(22, FontWeight.w700, 1.25, ink, -0.2),
      headlineSmall: style(20, FontWeight.w700, 1.3, ink),
      titleLarge: style(18, FontWeight.w600, 1.3, ink),
      titleMedium: style(16, FontWeight.w600, 1.35, ink),
      titleSmall: style(15, FontWeight.w600, 1.35, ink),
      bodyLarge: style(17, FontWeight.w400, 1.5, ink),
      bodyMedium: style(15, FontWeight.w400, 1.5, ink),
      bodySmall: style(14, FontWeight.w400, 1.45, inkSoft),
      labelLarge: style(16, FontWeight.w600, 1.25, ink),
      labelMedium: style(14, FontWeight.w500, 1.3, inkSoft),
      labelSmall: style(13, FontWeight.w500, 1.3, inkSoft),
    );
  }
}
