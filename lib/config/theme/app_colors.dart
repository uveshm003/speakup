import 'package:flutter/material.dart';

/// Light palette: ink on white paper, with claret for the voice and for the one thing to do next.
abstract final class AppColorsLight {
  AppColorsLight._();

  static const Color paper = Color(0xFFFFFFFF);
  static const Color mist = Color(0xFFF5F2F4);
  static const Color mistStrong = Color(0xFFEBE5E8);

  static const Color ink = Color(0xFF231A1F);
  static const Color inkSoft = Color(0xFF6B5D65);

  static const Color line = Color(0xFFDDD5DA);
  static const Color lineStrong = Color(0xFF8A7A83);

  static const Color claret = Color(0xFF7C1D3F);
  static const Color onClaret = Color(0xFFFFFFFF);

  /// Time that was cut short, and the target range of a measurement.
  static const Color claretMuted = Color(0xFFC9A5B2);

  /// An orange red, so that a problem never looks like the claret of a button.
  static const Color error = Color(0xFFA33B06);
  static const Color onError = Color(0xFFFFFFFF);
}

/// Dark palette: the same page with the lights down.
abstract final class AppColorsDark {
  AppColorsDark._();

  static const Color paper = Color(0xFF171114);
  static const Color mist = Color(0xFF231A1F);
  static const Color mistStrong = Color(0xFF34272D);

  static const Color ink = Color(0xFFF3ECEF);
  static const Color inkSoft = Color(0xFFB9A8B0);

  static const Color line = Color(0xFF3D2E35);
  static const Color lineStrong = Color(0xFF8F7B85);

  /// Words and lines. Too light to fill a button, which uses [claretFill].
  static const Color claret = Color(0xFFE58AA8);
  static const Color onClaret = Color(0xFF33071A);
  static const Color claretFill = Color(0xFFAC3560);
  static const Color onClaretFill = Color(0xFFFFFFFF);
  static const Color claretMuted = Color(0xFF7A4358);

  static const Color error = Color(0xFFF2976B);
  static const Color onError = Color(0xFF3A1200);
}

/// The page while someone is speaking. It is the same in both themes.
abstract final class AppColorsLive {
  AppColorsLive._();

  static const Color ground = Color(0xFF4F1029);
  static const Color ink = Color(0xFFFFFFFF);
  static const Color body = Color(0xFFF8E9EE);
  static const Color soft = Color(0xFFEBC6D2);
}
