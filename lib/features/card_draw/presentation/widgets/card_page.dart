import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_sheet.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/prompt_text.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/card_draw/presentation/widgets/edit_guide_vocab_sheet.dart';

/// A prompt with its notes: under it on a phone, beside it on a wide screen.
class CardPage extends StatelessWidget {
  const CardPage({required this.card, required this.onEdit, super.key});

  final TopicCard card;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final Widget meta = Text(cardMeta(card), style: Theme.of(context).textTheme.bodySmall);
    if (AppLayout.isWide(context)) {
      return PageBody(
        maxWidth: AppLayout.spreadWidth,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    meta,
                    const SizedBox(height: AppSpacing.md),
                    PromptText(card.title),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.huge),
              Expanded(
                flex: 2,
                child: CardNotes(card: card, onEdit: onEdit),
              ),
            ],
          ),
        ],
      );
    }
    return PageBody(
      children: <Widget>[
        PromptText(card.title),
        const SizedBox(height: AppSpacing.md),
        meta,
        const SizedBox(height: AppSpacing.xxl),
        CardNotes(card: card, onEdit: onEdit),
      ],
    );
  }
}

/// Opens the notes editor. Returns the card as saved, or null when nothing changed.
Future<TopicCard?> editCardNotes(BuildContext context, TopicCard card) {
  final CardRepository repo = context.read<CardRepository>();
  return showAppSheet<TopicCard>(context, (_) => EditGuideVocabSheet(card: card, repo: repo));
}
