import 'package:flutter/material.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

import '../../domain/entities/speech_metrics.dart';

/// The theme's tokens. The light theme does not register them, so fall back to the set for the current brightness.
SpeakUpThemeTokens coachTokens(BuildContext context) {
  final ThemeData theme = Theme.of(context);
  return theme.extension<SpeakUpThemeTokens>() ?? (theme.brightness == Brightness.dark ? SpeakUpThemeTokens.dark : SpeakUpThemeTokens.light);
}

Color bandColor(BuildContext context, MetricBand band) {
  final SpeakUpThemeTokens t = coachTokens(context);
  return switch (band) {
    MetricBand.good => t.scoreGood,
    MetricBand.fair => t.scoreFair,
    MetricBand.needsWork => t.scoreWeak,
  };
}

Color scoreColor(BuildContext context, int score) {
  final SpeakUpThemeTokens t = coachTokens(context);
  if (score >= 4) return t.scoreGood;
  if (score == 3) return t.scoreFair;
  return t.scoreWeak;
}

String formatSeconds(double seconds) {
  final int s = seconds.round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
