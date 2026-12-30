import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Colours that Material's [ColorScheme] has no slot for. Read them with [SpeakUpThemeTokens.of].
@immutable
class SpeakUpThemeTokens extends ThemeExtension<SpeakUpThemeTokens> {
  const SpeakUpThemeTokens({
    required this.mist,
    required this.mistStrong,
    required this.line,
    required this.lineStrong,
    required this.voice,
    required this.voiceMuted,
  });

  static const SpeakUpThemeTokens light = SpeakUpThemeTokens(
    mist: AppColorsLight.mist,
    mistStrong: AppColorsLight.mistStrong,
    line: AppColorsLight.line,
    lineStrong: AppColorsLight.lineStrong,
    voice: AppColorsLight.claret,
    voiceMuted: AppColorsLight.claretMuted,
  );

  static const SpeakUpThemeTokens dark = SpeakUpThemeTokens(
    mist: AppColorsDark.mist,
    mistStrong: AppColorsDark.mistStrong,
    line: AppColorsDark.line,
    lineStrong: AppColorsDark.lineStrong,
    voice: AppColorsDark.claret,
    voiceMuted: AppColorsDark.claretMuted,
  );

  /// The tokens of the nearest theme, or the set for its brightness when a bare [ThemeData] has none.
  static SpeakUpThemeTokens of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<SpeakUpThemeTokens>() ?? (theme.brightness == Brightness.dark ? dark : light);
  }

  /// Behind fields and side panels.
  final Color mist;

  /// A button that cannot be pressed, and the empty part of a track.
  final Color mistStrong;

  /// Hairlines between rows.
  final Color line;

  /// The rule under a field and the edge of an outlined button.
  final Color lineStrong;

  /// Time someone spoke for, wherever it is drawn.
  final Color voice;

  /// Time that was cut short, and the target range of a measurement.
  final Color voiceMuted;

  @override
  SpeakUpThemeTokens copyWith({Color? mist, Color? mistStrong, Color? line, Color? lineStrong, Color? voice, Color? voiceMuted}) {
    return SpeakUpThemeTokens(
      mist: mist ?? this.mist,
      mistStrong: mistStrong ?? this.mistStrong,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      voice: voice ?? this.voice,
      voiceMuted: voiceMuted ?? this.voiceMuted,
    );
  }

  @override
  SpeakUpThemeTokens lerp(ThemeExtension<SpeakUpThemeTokens>? other, double t) {
    if (other is! SpeakUpThemeTokens) return this;
    return SpeakUpThemeTokens(
      mist: Color.lerp(mist, other.mist, t)!,
      mistStrong: Color.lerp(mistStrong, other.mistStrong, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      voice: Color.lerp(voice, other.voice, t)!,
      voiceMuted: Color.lerp(voiceMuted, other.voiceMuted, t)!,
    );
  }
}
