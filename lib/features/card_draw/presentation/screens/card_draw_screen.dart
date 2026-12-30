import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_bloc.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_event.dart';
import 'package:speakup/features/card_draw/presentation/bloc/card_draw_state.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/card_draw/presentation/widgets/flip_draw_card.dart';

/// Card draw flow; expects [CardDrawBloc] above (provided by [GoRouter]).
class CardDrawScreen extends StatelessWidget {
  const CardDrawScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CardDrawBloc, CardDrawState>(
      builder: (BuildContext context, CardDrawState state) {
        final TopicCard? card = state.currentCard;
        final bool showCard = card != null && state.status != CardDrawStatus.failure && state.status != CardDrawStatus.empty;
        return Scaffold(
          appBar: AppBar(title: const Text('Your card')),
          body: showCard ? _Card(card: card, state: state) : _Message(state: state),
          bottomNavigationBar: showCard
              ? BottomActionBar(
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: () => context.read<CardDrawBloc>().add(const CardRedrawRequested()),
                          child: const Text('Redraw', maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 3,
                        child: FilledButton(
                          onPressed: () => context.push(AppRoutes.timerSetup, extra: card),
                          child: const Text('Practice this', maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.card, required this.state});

  final TopicCard card;
  final CardDrawState state;

  @override
  Widget build(BuildContext context) {
    final CardDrawBloc bloc = context.read<CardDrawBloc>();
    return SingleChildScrollView(
      padding: AppLayout.pagePadding(context),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: FlipDrawCard(
            key: ValueKey<String>(card.cardId),
            card: card,
            isFavorite: state.isFavorite,
            onFlipPhaseChanged: (bool animating) => bloc.add(CardDrawFlipPhaseChanged(animating)),
            onToggleFavorite: () => bloc.add(CardFavoriteToggled(card.cardId)),
            onRedraw: () => bloc.add(const CardRedrawRequested()),
            onOpenDetail: () => context.push(
              AppRoutes.cardDetail,
              extra: CardDetailRouteArgs(card: card, drawBloc: bloc),
            ),
          ),
        ),
      ),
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
        icon: Icons.error_outline,
        title: 'Could not draw a card',
        subtitle: state.errorMessage,
        action: FilledButton(
          onPressed: () => context.read<CardDrawBloc>().add(CardDrawRequested(category: state.filterCategory, difficulty: state.filterDifficulty)),
          child: const Text('Try again'),
        ),
      ),
      CardDrawStatus.empty => EmptyStateWidget(
        icon: Icons.sticky_note_2_outlined,
        title: 'No cards match',
        subtitle: 'Try another topic or difficulty.',
        action: FilledButton(onPressed: () => context.pop(), child: const Text('Change topic')),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}
