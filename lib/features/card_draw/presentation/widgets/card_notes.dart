import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/section_title.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';

/// Talking points and useful words of a card, one under the other.
class CardNotes extends StatelessWidget {
  const CardNotes({required this.card, super.key, this.onEdit});

  final TopicCard card;

  /// Offered when a section is empty.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SectionTitle(title: 'Talking points'),
        GuideList(guide: card.guide, onEdit: onEdit),
        const SizedBox(height: AppSpacing.xxl),
        const SectionTitle(title: 'Useful words'),
        VocabList(words: card.vocabBoost, onEdit: onEdit),
      ],
    );
  }
}

class GuideList extends StatelessWidget {
  const GuideList({required this.guide, super.key, this.onEdit});

  final List<String> guide;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    if (guide.isEmpty) return _Empty(message: 'No talking points on this card yet.', onEdit: onEdit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < guide.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 28),
                  child: Text('${i + 1}.', style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Expanded(child: Text(guide[i], style: text.bodyLarge)),
              ],
            ),
          ),
      ],
    );
  }
}

class VocabList extends StatelessWidget {
  const VocabList({required this.words, super.key, this.onEdit});

  final List<VocabWord> words;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (words.isEmpty) return _Empty(message: 'No words on this card yet.', onEdit: onEdit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final VocabWord w in words)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: w.word,
                    style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (w.meaning.isNotEmpty)
                    TextSpan(
                      text: '\n${w.meaning}',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message, this.onEdit});

  final String message;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(message, style: Theme.of(context).textTheme.bodyMedium),
        if (onEdit != null) TextButton(onPressed: onEdit, child: const Text('Add some')),
      ],
    );
  }
}
