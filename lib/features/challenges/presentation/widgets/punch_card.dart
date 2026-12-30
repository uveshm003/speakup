import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/features/challenges/domain/entities/challenge_progress.dart';

/// One box per day of a challenge: ticked when done, outlined in red for today.
class PunchCard extends StatelessWidget {
  const PunchCard({required this.days, super.key, this.progress, this.onDay});

  final int days;
  final ChallengeProgress? progress;

  /// Called with the 0-based day.
  final ValueChanged<int>? onDay;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    final int today = progress?.currentDay ?? -1;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: <Widget>[
          for (int day = 0; day < days; day++)
            Builder(
              builder: (BuildContext context) {
                final bool done = progress?.completedDays.contains(day) ?? false;
                final bool isToday = day == today;
                return Semantics(
                  button: onDay != null,
                  label: 'Day ${day + 1}${done ? ', done' : ''}${isToday ? ', today' : ''}',
                  excludeSemantics: true,
                  child: Material(
                    color: done ? scheme.primary : tokens.cardBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      side: BorderSide(
                        color: isToday
                            ? tokens.margin
                            : done
                            ? scheme.primary
                            : tokens.borderStrong,
                        width: isToday ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onDay == null ? null : () => onDay!(day),
                      child: SizedBox.square(
                        dimension: 40,
                        child: Center(
                          child: done ? Icon(Icons.check, size: 20, color: scheme.onPrimary) : Text('${day + 1}', style: theme.textTheme.labelMedium),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
