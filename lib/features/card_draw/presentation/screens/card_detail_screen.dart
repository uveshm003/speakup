import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/cue_card.dart';
import 'package:speakup/core/widgets/difficulty_badge.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_bloc.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_event.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_state.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_notes.dart';
import 'package:speakup/features/card_draw/presentation/widgets/edit_guide_vocab_sheet.dart';
import 'package:speakup/features/card_draw/presentation/widgets/flip_draw_card.dart';

/// Full topic card: guide + vocabulary. Optional [drawBloc] when opened from draw flow.
class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen({super.key, required this.card, this.drawBloc});

  final TopicCard card;
  final CardDrawBloc? drawBloc;

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  late TopicCard _card = widget.card;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// The card handed over by the previous page can be out of date, e.g. favourited since that list was loaded.
  Future<void> _reload() async {
    final result = await context.read<CardRepository>().getByCardId(_card.cardId);
    if (!mounted) return;
    result.fold((_) {}, (TopicCard fresh) => setState(() => _card = fresh));
  }

  Future<void> _toggleFavorite() async {
    final CardDrawBloc? drawBloc = widget.drawBloc;
    if (drawBloc != null && !drawBloc.isClosed && drawBloc.state.currentCard?.cardId == _card.cardId) {
      drawBloc.add(CardFavoriteToggled(_card.cardId));
      return;
    }
    if (_saving) return;
    _saving = true;
    final result = await context.read<CardRepository>().toggleFavorite(_card.cardId);
    _saving = false;
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message ?? 'Could not update favorites'))),
      (TopicCard c) => setState(() => _card = c),
    );
  }

  Future<void> _openEditSheet() async {
    final CardRepository repo = context.read<CardRepository>();
    final TopicCard? updated = await showModalBottomSheet<TopicCard>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EditGuideVocabSheet(card: _card, repo: repo),
    );
    if (updated != null && mounted) {
      setState(() => _card = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget page = Scaffold(
      appBar: AppBar(
        title: const Text('Card'),
        actions: <Widget>[
          IconButton(tooltip: 'Edit notes', onPressed: _openEditSheet, icon: const Icon(Icons.edit_outlined)),
          FavoriteButton(isFavorite: _card.isFavorite, onPressed: _toggleFavorite),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SingleChildScrollView(
        padding: AppLayout.pagePadding(context).copyWith(bottom: AppSpacing.huge),
        child: AppLayout.isWide(context)
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: _Topic(card: _card)),
                  const SizedBox(width: AppSpacing.xxxl),
                  Expanded(
                    child: CardNotes(card: _card, onEdit: _openEditSheet),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Topic(card: _card),
                  const SizedBox(height: AppSpacing.xxl),
                  CardNotes(card: _card, onEdit: _openEditSheet),
                ],
              ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          onPressed: () => context.push(AppRoutes.timerSetup, extra: _card),
          child: const Text('Practice this'),
        ),
      ),
    );

    if (widget.drawBloc == null) return page;
    return BlocListener<CardDrawBloc, CardDrawState>(
      bloc: widget.drawBloc,
      listenWhen: (CardDrawState p, CardDrawState c) => c.currentCard?.cardId == _card.cardId && p.currentCard != c.currentCard,
      listener: (BuildContext context, CardDrawState state) => setState(() => _card = state.currentCard!),
      child: page,
    );
  }
}

class _Topic extends StatelessWidget {
  const _Topic({required this.card});

  final TopicCard card;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = Theme.of(context).textTheme.headlineMedium!.copyWith(height: 1.45);
    return CueCard(
      ruleStyle: style,
      heading: CueCardHeading(category: card.category, difficulty: SpeakUpDifficulty.values.byName(card.difficulty.name)),
      child: Text(card.title, style: style),
    );
  }
}
