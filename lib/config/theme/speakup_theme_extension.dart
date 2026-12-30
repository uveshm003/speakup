import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Colours that Material's [ColorScheme] has no slot for. Read them with [SpeakUpThemeTokens.of].
@immutable
class SpeakUpThemeTokens extends ThemeExtension<SpeakUpThemeTokens> {
  const SpeakUpThemeTokens({
    required this.cardBackground,
    required this.pageBackground,
    required this.border,
    required this.borderStrong,
    required this.rule,
    required this.margin,
    required this.live,
    required this.onLive,
    required this.scoreGood,
    required this.scoreFair,
    required this.scoreWeak,
  });

  static const SpeakUpThemeTokens light = SpeakUpThemeTokens(
    cardBackground: AppColorsLight.card,
    pageBackground: AppColorsLight.desk,
    border: AppColorsLight.border,
    borderStrong: AppColorsLight.borderStrong,
    rule: AppColorsLight.rule,
    margin: AppColorsLight.margin,
    live: AppColorsLight.live,
    onLive: AppColorsLight.onLive,
    scoreGood: AppColorsLight.scoreGood,
    scoreFair: AppColorsLight.scoreFair,
    scoreWeak: AppColorsLight.scoreWeak,
  );

  static const SpeakUpThemeTokens dark = SpeakUpThemeTokens(
    cardBackground: AppColorsDark.card,
    pageBackground: AppColorsDark.desk,
    border: AppColorsDark.border,
    borderStrong: AppColorsDark.borderStrong,
    rule: AppColorsDark.rule,
    margin: AppColorsDark.margin,
    live: AppColorsDark.live,
    onLive: AppColorsDark.onLive,
    scoreGood: AppColorsDark.scoreGood,
    scoreFair: AppColorsDark.scoreFair,
    scoreWeak: AppColorsDark.scoreWeak,
  );

  /// The tokens of the nearest theme, or the set for its brightness when a bare [ThemeData] has none.
  static SpeakUpThemeTokens of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<SpeakUpThemeTokens>() ?? (theme.brightness == Brightness.dark ? dark : light);
  }

  final Color cardBackground;
  final Color pageBackground;
  final Color border;
  final Color borderStrong;

  /// Pale blue lines ruled across a card.
  final Color rule;

  /// Red line under a card's heading.
  final Color margin;

  /// The microphone and anything that is recording.
  final Color live;
  final Color onLive;

  final Color scoreGood;
  final Color scoreFair;
  final Color scoreWeak;

  @override
  SpeakUpThemeTokens copyWith({
    Color? cardBackground,
    Color? pageBackground,
    Color? border,
    Color? borderStrong,
    Color? rule,
    Color? margin,
    Color? live,
    Color? onLive,
    Color? scoreGood,
    Color? scoreFair,
    Color? scoreWeak,
  }) {
    return SpeakUpThemeTokens(
      cardBackground: cardBackground ?? this.cardBackground,
      pageBackground: pageBackground ?? this.pageBackground,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      rule: rule ?? this.rule,
      margin: margin ?? this.margin,
      live: live ?? this.live,
      onLive: onLive ?? this.onLive,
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
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      margin: Color.lerp(margin, other.margin, t)!,
      live: Color.lerp(live, other.live, t)!,
      onLive: Color.lerp(onLive, other.onLive, t)!,
      scoreGood: Color.lerp(scoreGood, other.scoreGood, t)!,
      scoreFair: Color.lerp(scoreFair, other.scoreFair, t)!,
      scoreWeak: Color.lerp(scoreWeak, other.scoreWeak, t)!,
    );
  }
}
