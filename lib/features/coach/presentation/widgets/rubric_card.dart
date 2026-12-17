import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_radius.dart';
import 'package:speakup/config/theme/app_spacing.dart';

import '../../domain/entities/feedback_report.dart';
import 'coach_style.dart';

/// One judged dimension: the score, the comment and the speaker's own words as evidence.
class RubricCard extends StatelessWidget {
  const RubricCard({required this.title, required this.score, super.key});

  final String title;
  final RubricScore score;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color c = scoreColor(context, score.score);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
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
              Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.full)),
                child: Text('${score.score} / 5', style: theme.textTheme.labelLarge?.copyWith(color: c)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(score.comment, style: theme.textTheme.bodyMedium),
          if (score.evidence.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: c, width: 3)),
              ),
              child: Text('"${score.evidence}"', style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            ),
          ],
        ],
      ),
    );
  }
}
