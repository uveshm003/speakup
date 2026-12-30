import 'package:flutter/material.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';

import '../../domain/entities/feedback_report.dart';

/// One judged dimension: the score, the comment and the speaker's own words as evidence.
class RubricRow extends StatelessWidget {
  const RubricRow({required this.title, required this.score, super.key});

  final String title;
  final RubricScore score;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final SpeakUpThemeTokens tokens = SpeakUpThemeTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text(title, style: text.titleMedium)),
                const SizedBox(width: AppSpacing.md),
                ExcludeSemantics(
                  child: Row(
                    children: <Widget>[
                      for (int i = 1; i <= 5; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: SizedBox(width: 6, height: 16, child: ColoredBox(color: i <= score.score ? tokens.voice : tokens.mistStrong)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('${score.score} of 5', style: text.titleSmall),
              ],
            ),
            if (score.comment.isNotEmpty) ...<Widget>[const SizedBox(height: AppSpacing.xs), Text(score.comment, style: text.bodyMedium)],
            if (score.evidence.isNotEmpty) ...<Widget>[const SizedBox(height: AppSpacing.sm), Text('“${score.evidence}”', style: text.headlineSmall)],
          ],
        ),
      ),
    );
  }
}
