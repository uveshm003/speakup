import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/difficulty_badge.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_event.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_state.dart';
import 'package:speakup/features/custom_categories/presentation/models/create_card_route_args.dart';

/// The cards in one of the user's groups.
class CategoryDetailScreen extends StatefulWidget {
  const CategoryDetailScreen({required this.category, super.key});

  final CustomCategory category;

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => context.read<CustomCardBloc>().add(CardsLoadRequested(widget.category.categoryId));

  Future<void> _edit([TopicCard? card]) async {
    final Object? saved = await context.push(
      AppRoutes.createCard,
      extra: CreateCardRouteArgs(category: widget.category, existingCard: card),
    );
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CustomCardBloc, CustomCardState>(
      listenWhen: (CustomCardState p, CustomCardState c) => c.pendingDeletion != null && c.pendingDeletion != p.pendingDeletion,
      listener: (BuildContext context, CustomCardState state) {
        final CustomCardBloc bloc = context.read<CustomCardBloc>();
        showUndoSnackBar(
          context,
          message: 'Card deleted',
          onUndo: () {
            if (!bloc.isClosed) bloc.add(const CardDeleteUndoRequested());
          },
        );
      },
      builder: (BuildContext context, CustomCardState state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.category.name),
            actions: <Widget>[
              if (state.cards.isNotEmpty) IconButton(tooltip: 'Add a card', icon: const Icon(Icons.add), onPressed: _edit),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          body: state.cards.isNotEmpty
              ? SingleChildScrollView(
                  padding: AppLayout.pagePadding(context),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: <Widget>[
                        for (final (int i, TopicCard card) in state.cards.indexed) ...<Widget>[
                          if (i > 0) const Divider(),
                          SwipeToDelete(
                            id: card.cardId,
                            onDelete: () => context.read<CustomCardBloc>().add(CardDeleteRequested(card.cardId)),
                            child: ListTile(
                              onTap: () => _edit(card),
                              title: Text(card.title),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: AppSpacing.xs),
                                child: DifficultyBadge(difficulty: SpeakUpDifficulty.values.byName(card.difficulty.name)),
                              ),
                              trailing: const Icon(Icons.edit_outlined, semanticLabel: 'Edit'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : switch (state.status) {
                  CustomCardStatus.success => EmptyStateWidget(
                    icon: Icons.sticky_note_2_outlined,
                    title: 'No cards in here yet',
                    subtitle: 'Write a topic, and notes to go with it if you like.',
                    action: FilledButton(onPressed: _edit, child: const Text('Add a card')),
                  ),
                  CustomCardStatus.failure => EmptyStateWidget(
                    icon: Icons.error_outline,
                    title: 'Could not load these cards',
                    subtitle: state.errorMessage,
                    action: FilledButton(onPressed: _load, child: const Text('Try again')),
                  ),
                  _ => const Center(child: CircularProgressIndicator()),
                },
          bottomNavigationBar: state.cards.isEmpty
              ? null
              : BottomActionBar(
                  child: FilledButton(
                    onPressed: () => context.push(
                      Uri(path: AppRoutes.cardDraw, queryParameters: <String, String>{'category': 'custom:${widget.category.categoryId}'}).toString(),
                    ),
                    child: const Text('Draw from this group'),
                  ),
                ),
        );
      },
    );
  }
}
