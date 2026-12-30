import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_bloc.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_event.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_state.dart';
import 'package:speakup/features/card_draw/presentation/widgets/card_page.dart';
import 'package:speakup/features/card_draw/presentation/widgets/save_card_button.dart';

/// A card drawn at random; expects [CardDrawBloc] above (provided by the router).
class CardDrawScreen extends StatelessWidget {
  const CardDrawScreen({super.key});

  Future<void> _edit(BuildContext context, TopicCard card) async {
    final CardDrawBloc bloc = context.read<CardDrawBloc>();
    final TopicCard? updated = await editCardNotes(context, card);
    if (updated != null && !bloc.isClosed) bloc.add(CardNotesEdited(updated));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CardDrawBloc, CardDrawState>(
      builder: (BuildContext context, CardDrawState state) {
        final CardDrawBloc bloc = context.read<CardDrawBloc>();
        final TopicCard? card = state.currentCard;
        if (card == null || state.status == CardDrawStatus.failure || state.status == CardDrawStatus.empty) {
          return Scaffold(
            appBar: AppBar(),
            body: _Message(state: state),
          );
        }
        void redraw() => bloc.add(const CardRedrawRequested());
        return Scaffold(
          appBar: AppBar(
            actions: <Widget>[
              BarActions(
                children: <Widget>[
                  TextButton(onPressed: () => _edit(context, card), child: const Text('Edit notes')),
                  SaveWord(saved: state.isFavorite, onPressed: () => bloc.add(CardFavoriteToggled(card.cardId))),
                ],
              ),
            ],
          ),
          body: GestureDetector(
            onHorizontalDragEnd: (DragEndDetails d) {
              if (d.velocity.pixelsPerSecond.dx.abs() > 280) redraw();
            },
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
              child: CardPage(key: ValueKey<String>(card.cardId), card: card, onEdit: () => _edit(context, card)),
            ),
          ),
          bottomNavigationBar: BottomActionBar(
            pageWidth: AppLayout.isWide(context) ? AppLayout.spreadWidth : null,
            child: ActionPair(
              primary: 'Speak on this',
              onPrimary: () => context.push(AppRoutes.timerSetup, extra: card),
              secondary: 'Draw another',
              onSecondary: redraw,
            ),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.state});

  final CardDrawState state;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      CardDrawStatus.failure => EmptyStateWidget(
        title: 'A card could not be drawn.',
        subtitle: state.errorMessage,
        action: FilledButton(
          onPressed: () => context.read<CardDrawBloc>().add(CardDrawRequested(category: state.filterCategory, difficulty: state.filterDifficulty)),
          child: const Text('Try again'),
        ),
      ),
      CardDrawStatus.empty => EmptyStateWidget(
        title: 'There are no cards here at this level.',
        subtitle: 'Try another topic, or any level.',
        action: FilledButton(onPressed: () => context.go(AppRoutes.topics), child: const Text('See the topics')),
      ),
      _ => const LoadingWidget(message: 'Drawing a card…'),
    };
  }
}
