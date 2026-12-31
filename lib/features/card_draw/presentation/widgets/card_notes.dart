import 'package:flutter/material.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_colors.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/whole_words.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/entities/vocab_word.dart';

/// Talking points and useful words of a card, one under the other.
class CardNotes extends StatelessWidget {
  const CardNotes({required this.card, super.key, this.onEdit, this.live = false});

  final TopicCard card;

  /// Offered when a section is empty.
  final VoidCallback? onEdit;

  /// Drawn on the claret page someone is speaking from: parts with nothing in them are left out.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final bool points = card.guide.isNotEmpty || !live;
    final bool words = card.vocabBoost.isNotEmpty || !live;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (points) ...<Widget>[
          if (!live) const _Heading('Talking points'),
          if (card.guide.isEmpty)
            _Empty('There are no talking points on this card yet.', onEdit: onEdit)
          else
            GuideList(guide: card.guide, live: live),
        ],
        if (points && words) const SizedBox(height: AppSpacing.lg),
        if (words) ...<Widget>[
          _Heading('Useful words', live: live),
          if (card.vocabBoost.isEmpty)
            _Empty('There are no words on this card yet.', onEdit: onEdit)
          else
            VocabList(words: card.vocabBoost, live: live),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.live = false});

  final String text;
  final bool live;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: live ? AppColorsLive.soft : null)),
    ),
  );
}

class GuideList extends StatelessWidget {
  const GuideList({required this.guide, super.key, this.live = false});

  final List<String> guide;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(context).textTheme.headlineSmall?.copyWith(color: live ? AppColorsLive.body : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final String point in guide)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: WholeWords(point, style: style),
          ),
      ],
    );
  }
}

class VocabList extends StatelessWidget {
  const VocabList({required this.words, super.key, this.live = false});

  final List<VocabWord> words;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? word = text.headlineSmall?.copyWith(fontSize: 18, fontWeight: FontWeight.w600, color: live ? AppColorsLive.ink : null);
    final TextStyle? meaning = text.bodySmall?.copyWith(color: live ? AppColorsLive.soft : null);
    final Color line = live ? AppColorsLive.soft.withValues(alpha: 0.3) : Theme.of(context).colorScheme.outlineVariant;
    // Word and meaning side by side, until large text leaves too little room for both.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final bool stacked = AppLayout.isTight(context, c.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final VocabWord w in words)
              MergeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: line)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              WholeWords(w.word, style: word),
                              if (w.meaning.isNotEmpty) Text(w.meaning, style: meaning),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: <Widget>[
                              // Meanings line up, and a long word takes the room it needs rather than breaking.
                              ConstrainedBox(
                                constraints: BoxConstraints(minWidth: c.maxWidth * 0.38, maxWidth: c.maxWidth * 0.6),
                                child: WholeWords(w.word, style: word),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: Text(w.meaning, style: meaning)),
                            ],
                          ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message, {this.onEdit});

  final String message;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(message, style: Theme.of(context).textTheme.bodySmall),
        if (onEdit != null)
          Flush.left(
            child: TextButton(onPressed: onEdit, child: const Text('Add some')),
          ),
      ],
    );
  }
}
