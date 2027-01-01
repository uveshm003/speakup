import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';

/// The days of a challenge, a week to a row. A day that was done has a bar standing on its number.
class DayBars extends StatelessWidget {
  const DayBars({required this.days, super.key, this.progress, this.onDay});

  final int days;
  final ChallengeProgress? progress;

  /// Called with the 0-based day.
  final ValueChanged<int>? onDay;

  @override
  Widget build(BuildContext context) {
    final int today = progress?.currentDay ?? -1;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          children: <Widget>[
            for (int week = 0; week < days; week += 7)
              Row(
                children: <Widget>[
                  for (int day = week; day < week + 7; day++)
                    Expanded(
                      child: day >= days
                          ? const SizedBox.shrink()
                          : _Day(
                              day: day,
                              done: progress?.completedDays.contains(day) ?? false,
                              today: day == today,
                              // A day still to come has no prompt yet.
                              onTap: onDay == null || day > today ? null : () => onDay!(day),
                            ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.done, required this.today, required this.onTap});

  final int day;
  final bool done;
  final bool today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return Semantics(
      button: onTap != null,
      label: 'Day ${day + 1}${done ? ', done' : ''}${today ? ', today' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              SizedBox(
                width: 8,
                height: done ? 28 : 2,
                child: ColoredBox(color: done ? tokens.voice : tokens.lineStrong),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${day + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontFeatures: AppTextStyles.figures,
                  fontWeight: today ? FontWeight.w800 : null,
                  color: today ? theme.colorScheme.onSurface : null,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
