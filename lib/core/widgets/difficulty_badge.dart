import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_radius.dart';

enum SpeakUpDifficulty { beginner, intermediate, advanced }

/// Level shown as one, two or three filled bars plus its name, so it never relies on colour.
class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge({required this.difficulty, super.key});

  final SpeakUpDifficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String label = switch (difficulty) {
      SpeakUpDifficulty.beginner => 'Beginner',
      SpeakUpDifficulty.intermediate => 'Intermediate',
      SpeakUpDifficulty.advanced => 'Advanced',
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < 3; i++)
          Container(
            width: 4,
            height: 12,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: i <= difficulty.index ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
          ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelMedium),
        ),
      ],
    );
  }
}
