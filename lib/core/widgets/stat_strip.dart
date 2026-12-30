import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';

/// A row of figures divided by hairlines: "4 day streak | 1 today | 12 in total".
class StatStrip extends StatelessWidget {
  const StatStrip({required this.stats, super.key});

  final List<({String value, String label})> stats;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            for (int i = 0; i < stats.length; i++) ...<Widget>[
              if (i > 0) const VerticalDivider(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(stats[i].value, style: theme.textTheme.headlineLarge?.copyWith(height: 1.1)),
                      ),
                      Text(stats[i].label, style: theme.textTheme.labelMedium),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
