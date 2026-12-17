import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Extra tokens available via `Theme.of(context).extension<SpeakUpThemeTokens>()`.
@immutable
class SpeakUpThemeTokens extends ThemeExtension<SpeakUpThemeTokens> {
  const SpeakUpThemeTokens({
    required this.difficultyBeginner,
    required this.difficultyIntermediate,
    required this.difficultyAdvanced,
    required this.cardBackground,
    required this.pageBackground,
    required this.border,
    required this.borderStrong,
    required this.scoreGood,
    required this.scoreFair,
    required this.scoreWeak,
  });

  final Color difficultyBeginner;
  final Color difficultyIntermediate;
  final Color difficultyAdvanced;
  final Color cardBackground;
  final Color pageBackground;
  final Color border;
  final Color borderStrong;

  /// Coach results: in range, close, and needs work.
  final Color scoreGood;
  final Color scoreFair;
  final Color scoreWeak;

  static const SpeakUpThemeTokens light = SpeakUpThemeTokens(
    difficultyBeginner: AppColorsNew.beginner,
    difficultyIntermediate: AppColorsNew.intermediate,
    difficultyAdvanced: AppColorsNew.advanced,
    cardBackground: AppColorsNew.cardBackground,
    pageBackground: AppColorsNew.background,
    border: AppColorsNew.border,
    borderStrong: AppColorsNew.borderStrong,
    scoreGood: AppColorsNew.success,
    scoreFair: AppColorsNew.warning,
    scoreWeak: AppColorsNew.error,
  );

  static const SpeakUpThemeTokens dark = SpeakUpThemeTokens(
    difficultyBeginner: AppColorsDark.beginner,
    difficultyIntermediate: AppColorsDark.intermediate,
    difficultyAdvanced: AppColorsDark.advanced,
    cardBackground: AppColorsDark.cardBackground,
    pageBackground: AppColorsDark.background,
    border: AppColorsDark.border,
    borderStrong: AppColorsDark.borderStrong,
    scoreGood: AppColorsDark.success,
    scoreFair: AppColorsDark.warning,
    scoreWeak: AppColorsDark.error,
  );

  @override
  SpeakUpThemeTokens copyWith({
    Color? difficultyBeginner,
    Color? difficultyIntermediate,
    Color? difficultyAdvanced,
    Color? cardBackground,
    Color? pageBackground,
    Color? border,
    Color? borderStrong,
    Color? scoreGood,
    Color? scoreFair,
    Color? scoreWeak,
  }) {
    return SpeakUpThemeTokens(
      difficultyBeginner: difficultyBeginner ?? this.difficultyBeginner,
      difficultyIntermediate: difficultyIntermediate ?? this.difficultyIntermediate,
      difficultyAdvanced: difficultyAdvanced ?? this.difficultyAdvanced,
      cardBackground: cardBackground ?? this.cardBackground,
      pageBackground: pageBackground ?? this.pageBackground,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      scoreGood: scoreGood ?? this.scoreGood,
      scoreFair: scoreFair ?? this.scoreFair,
      scoreWeak: scoreWeak ?? this.scoreWeak,
    );
  }

  @override
  SpeakUpThemeTokens lerp(ThemeExtension<SpeakUpThemeTokens>? other, double t) {
    if (other is! SpeakUpThemeTokens) {
      return this;
    }
    return SpeakUpThemeTokens(
      difficultyBeginner: Color.lerp(difficultyBeginner, other.difficultyBeginner, t)!,
      difficultyIntermediate: Color.lerp(difficultyIntermediate, other.difficultyIntermediate, t)!,
      difficultyAdvanced: Color.lerp(difficultyAdvanced, other.difficultyAdvanced, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      scoreGood: Color.lerp(scoreGood, other.scoreGood, t)!,
      scoreFair: Color.lerp(scoreFair, other.scoreFair, t)!,
      scoreWeak: Color.lerp(scoreWeak, other.scoreWeak, t)!,
    );
  }
}
