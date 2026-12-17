import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';

import '../../domain/entities/speech_metrics.dart';
import 'coach_style.dart';

/// One measured number with its band, such as pace or fillers.
class MetricTile extends StatelessWidget {
  const MetricTile({required this.label, required this.value, required this.detail, this.band, super.key});

  final String label;
  final String value;
  final String detail;
  final MetricBand? band;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = band == null ? theme.colorScheme.primary : bandColor(context, band!);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: coachTokens(context).cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: coachTokens(context).border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: AppSpacing.sm,
                height: AppSpacing.sm,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(label, style: theme.textTheme.labelMedium)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: theme.textTheme.headlineMedium),
          Text(detail, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
