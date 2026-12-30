import 'package:flutter/material.dart';

/// Light palette: a white index card on a cool grey desk, written on in ink.
///
/// Red is kept for speaking (the microphone, recording) and for the rule across the top of a card.
abstract final class AppColorsLight {
  AppColorsLight._();

  static const Color desk = Color(0xFFE6EAF0);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardMuted = Color(0xFFF2F5F9);
  static const Color cardStrong = Color(0xFFD8DFE9);

  static const Color ink = Color(0xFF16203A);
  static const Color inkSoft = Color(0xFF465270);
  static const Color inkFaint = Color(0xFF59657F);
  static const Color onInk = Color(0xFFFFFFFF);

  static const Color border = Color(0xFFC6CEDB);
  static const Color borderStrong = Color(0xFF7E8BA3);

  /// The pale blue lines ruled across a card.
  static const Color rule = Color(0xFFC9DDF1);

  /// The red line under a card's heading.
  static const Color margin = Color(0xFFDB4437);

  static const Color live = Color(0xFFC62B20);
  static const Color onLive = Color(0xFFFFFFFF);
  static const Color liveContainer = Color(0xFFFBE4E1);
  static const Color onLiveContainer = Color(0xFF6E130C);

  static const Color error = Color(0xFFA3142A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFF9DEE1);
  static const Color onErrorContainer = Color(0xFF5E0A17);

  static const Color scoreGood = Color(0xFF1C6E46);
  static const Color scoreFair = Color(0xFF835300);
  static const Color scoreWeak = Color(0xFFA3142A);
}

/// Dark palette: the same card under a lamp at night.
abstract final class AppColorsDark {
  AppColorsDark._();

  static const Color desk = Color(0xFF0E131E);
  static const Color card = Color(0xFF1A2232);
  static const Color cardMuted = Color(0xFF222C3F);
  static const Color cardStrong = Color(0xFF303C53);

  static const Color ink = Color(0xFFEAEEF6);
  static const Color inkSoft = Color(0xFFB0BACD);
  static const Color inkFaint = Color(0xFF96A1B7);
  static const Color onInk = Color(0xFF141B2B);

  static const Color border = Color(0xFF313C52);
  static const Color borderStrong = Color(0xFF6C7992);

  static const Color rule = Color(0xFF2B3D59);
  static const Color margin = Color(0xFFF0685B);

  static const Color live = Color(0xFFFF7A6D);
  static const Color onLive = Color(0xFF330502);
  static const Color liveContainer = Color(0xFF4A1A17);
  static const Color onLiveContainer = Color(0xFFFFDAD5);

  static const Color error = Color(0xFFFF8E9B);
  static const Color onError = Color(0xFF3F0510);
  static const Color errorContainer = Color(0xFF4F1622);
  static const Color onErrorContainer = Color(0xFFFFD9DD);

  static const Color scoreGood = Color(0xFF79D3A2);
  static const Color scoreFair = Color(0xFFF0BC5E);
  static const Color scoreWeak = Color(0xFFFF8E9B);
}

/// Ink colours that tell the built-in topics apart. None is red, which means "speaking".
abstract final class AppColorsCategory {
  AppColorsCategory._();

  static const Color plum = Color(0xFF7A3E6B);
  static const Color blue = Color(0xFF2B5A9E);
  static const Color moss = Color(0xFF3D6D2F);
  static const Color slate = Color(0xFF3E5C76);
  static const Color rust = Color(0xFF98501C);
  static const Color umber = Color(0xFF5F5347);
  static const Color rose = Color(0xFF954068);
  static const Color violet = Color(0xFF5A4A9C);
  static const Color pine = Color(0xFF2A6B62);
  static const Color clay = Color(0xFF8C4A3C);
  static const Color ochre = Color(0xFF7C5A00);

  /// The same ink, lightened to stay readable on the dark card.
  static Color onDark(Color ink) => Color.lerp(ink, const Color(0xFFFFFFFF), 0.55)!;
}
