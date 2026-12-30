import 'dart:math' show Random;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/speakup_theme_extension.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/difficulty_badge.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/page_header.dart';
import 'package:speakup/core/widgets/shimmer_widget.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_state.dart';

/// Favorites tab: saved cards, by topic, with a button that draws one of them.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String? _topic;

  void _open(TopicCard card) => context.push(AppRoutes.cardDetail, extra: CardDetailRouteArgs(card: card));

  void _remove(TopicCard card) {
    final FavoritesBloc bloc = context.read<FavoritesBloc>()..add(FavoriteRemoved(card.cardId));
    showUndoSnackBar(context, message: 'Removed from favorites', onUndo: () => bloc.add(FavoriteRestored(card.cardId)));
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets pad = AppLayout.pagePadding(context);

    return BlocConsumer<FavoritesBloc, FavoritesState>(
      listenWhen: (FavoritesState p, FavoritesState c) => c.errorMessage != null && c.errorMessage != p.errorMessage && c.cards.isNotEmpty,
      listener: (BuildContext context, FavoritesState state) => ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
      builder: (BuildContext context, FavoritesState state) {
        final List<String> topics = state.cards.map((TopicCard c) => c.category).toSet().toList()..sort();
        // The chosen topic goes away with its last card.
        final String? topic = topics.contains(_topic) ? _topic : null;
        final List<TopicCard> cards = topic == null ? state.cards : state.cards.where((TopicCard c) => c.category == topic).toList();

        return Scaffold(
          floatingActionButton: cards.length < 2
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _open(cards[Random().nextInt(cards.length)]),
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Pick one for me'),
                ),
          body: CustomScrollView(
            slivers: <Widget>[
              const PageHeader(title: 'Favorites'),
              if (state.cards.isEmpty)
                switch (state.status) {
                  FavoritesStatus.success => SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateWidget(
                      icon: Icons.favorite_border,
                      title: 'No favorites yet',
                      subtitle: 'Tap the heart on a card to keep it here.',
                      action: FilledButton(onPressed: () => context.push(AppRoutes.categorySelect), child: const Text('Draw a card')),
                    ),
                  ),
                  FavoritesStatus.failure => SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateWidget(
                      icon: Icons.error_outline,
                      title: 'Could not load your favorites',
                      subtitle: state.errorMessage,
                      action: FilledButton(
                        onPressed: () => context.read<FavoritesBloc>().add(const FavoritesLoadRequested()),
                        child: const Text('Try again'),
                      ),
                    ),
                  ),
                  _ => const SliverFillRemaining(child: ShimmerListPlaceholder(itemHeight: 100)),
                }
              else ...<Widget>[
                if (topics.length > 1)
                  SliverPadding(
                    padding: pad.copyWith(bottom: 0),
                    sliver: SliverToBoxAdapter(
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          ChoiceChip(label: const Text('All'), selected: topic == null, onSelected: (_) => setState(() => _topic = null)),
                          for (final String t in topics)
                            ChoiceChip(label: Text(t), selected: topic == t, onSelected: (_) => setState(() => _topic = t)),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  // Room for the button to clear the last card.
                  padding: pad.copyWith(bottom: AppSpacing.huge * 2),
                  sliver: SliverList.separated(
                    itemCount: cards.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (BuildContext context, int i) =>
                        _FavoriteCard(card: cards[i], onOpen: () => _open(cards[i]), onRemove: () => _remove(cards[i])),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.card, required this.onOpen, required this.onRemove});

  final TopicCard card;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CategoryLabel(category: card.category),
                ),
              ),
              IconButton(
                tooltip: 'Remove from favorites',
                icon: const Icon(Icons.favorite),
                color: SpeakUpThemeTokens.of(context).live,
                onPressed: onRemove,
              ),
            ],
          ),
          Text(card.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          DifficultyBadge(difficulty: SpeakUpDifficulty.values.byName(card.difficulty.name)),
        ],
      ),
    );
  }
}
