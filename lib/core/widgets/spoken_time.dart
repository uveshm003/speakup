import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

/// "45 seconds", "1 minute", "12 minutes": time spoken, as people would say it.
String spokenAmount(int seconds) {
  if (seconds < 60) return '$seconds ${seconds == 1 ? 'second' : 'seconds'}';
  final int minutes = (seconds / 60).round();
  return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
}

/// A line as long as the time spoken, one pixel to the second until it runs out of room.
class SpokenLine extends StatelessWidget {
  const SpokenLine({required this.seconds, required this.label, super.key, this.cutShort = false});

  final int seconds;
  final String label;

  /// Paler, for a session that was stopped early.
  final bool cutShort;

  @override
  Widget build(BuildContext context) {
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => Row(
        children: <Widget>[
          Flexible(
            child: SizedBox(
              width: seconds.clamp(4, 3600).toDouble(),
              height: 4,
              child: ColoredBox(color: cutShort ? tokens.voiceMuted : tokens.voice),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          ConstrainedBox(
            // Always leaves a piece of the line showing.
            constraints: BoxConstraints(maxWidth: c.maxWidth * 0.75),
            child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 15)),
          ),
        ],
      ),
    );
  }
}

/// Seven bars, Monday first, each as tall as the time spoken that day.
class WeekBars extends StatelessWidget {
  const WeekBars({required this.seconds, required this.today, super.key});

  /// Seconds spoken on each day of this week, Monday first.
  final List<int> seconds;

  /// 0 for Monday.
  final int today;

  static const double _height = 44;
  static const List<String> _letters = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const List<String> _names = <String>['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    // Two minutes is a full bar until a day goes past it.
    final int most = seconds.fold(120, (int a, int b) => a > b ? a : b);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int d = 0; d < 7; d++)
            Semantics(
              label: '${_names[d]}, ${seconds[d] == 0 ? 'nothing spoken' : spokenAmount(seconds[d])}',
              excludeSemantics: true,
              child: SizedBox(
                width: 27,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 8,
                      height: seconds[d] == 0 ? 2 : (seconds[d] / most * _height).clamp(6, _height),
                      child: ColoredBox(color: seconds[d] == 0 ? tokens.line : tokens.voice),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _letters[d],
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontFeatures: AppTextStyles.figures,
                        fontWeight: d == today ? FontWeight.w800 : null,
                        color: d == today ? theme.colorScheme.onSurface : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
