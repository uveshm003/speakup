import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_page.dart';
import 'package:speakup/features/card_draw/presentation/widgets/save_card_button.dart';

/// One card, opened from the practice page, a list or a past session.
class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen({super.key, required this.card});

  final TopicCard card;

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  late TopicCard _card = widget.card;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// The card handed over by the previous page can be out of date, e.g. saved since that list was loaded.
  Future<void> _reload() async {
    final result = await context.read<CardRepository>().getByCardId(_card.cardId);
    if (!mounted) return;
    result.fold((_) {}, (TopicCard fresh) => setState(() => _card = fresh));
  }

  Future<void> _edit() async {
    final TopicCard? updated = await editCardNotes(context, _card);
    if (updated != null && mounted) setState(() => _card = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          BarActions(
            children: <Widget>[
              TextButton(onPressed: _edit, child: const Text('Edit notes')),
              SaveCardButton(card: _card, onChanged: (TopicCard c) => setState(() => _card = c)),
            ],
          ),
        ],
      ),
      body: CardPage(card: _card, onEdit: _edit),
      bottomNavigationBar: BottomActionBar(
        pageWidth: AppLayout.isWide(context) ? AppLayout.spreadWidth : null,
        child: FilledButton(
          onPressed: () => context.push(AppRoutes.timerSetup, extra: _card),
          child: const Text('Speak on this'),
        ),
      ),
    );
  }
}
