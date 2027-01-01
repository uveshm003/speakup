import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/domain/repositories/card_repository.dart';
import 'package:speakup/core/widgets/prompt_text.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_event.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_card_state.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_event.dart';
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
        final CustomCategoryBloc groups = context.read<CustomCategoryBloc>();
        final CardRepository cards = context.read<CardRepository>();
        final TopicCard card = state.pendingDeletion!;
        showUndoSnackBar(
          context,
          message: 'Card deleted',
          onUndo: () async {
            if (!bloc.isClosed) return bloc.add(const CardDeleteUndoRequested());
            // Leaving the page deleted the card for good, but the offer to undo is still on the screen.
            await cards.addCustomCard(card);
            if (!groups.isClosed) groups.add(const CategoriesLoadRequested());
          },
        );
      },
      builder: (BuildContext context, CustomCardState state) {
        return Scaffold(
          appBar: AppBar(
            actions: <Widget>[
              BarActions(
                children: <Widget>[if (state.cards.isNotEmpty) TextButton(onPressed: _edit, child: const Text('Add a card'))],
              ),
            ],
          ),
          body: state.cards.isEmpty && state.status != CustomCardStatus.success && state.status != CustomCardStatus.failure
              ? const LoadingWidget(message: 'Finding the cards…')
              : PageBody(
                  children: <Widget>[
                    Semantics(header: true, child: Text(widget.category.name, style: Theme.of(context).textTheme.titleLarge)),
                    const SizedBox(height: AppSpacing.sm),
                    for (final TopicCard card in state.cards)
                      SwipeToDelete(
                        id: card.cardId,
                        onDelete: () => context.read<CustomCardBloc>().add(CardDeleteRequested(card.cardId)),
                        child: RuledRow(
                          title: card.title,
                          spoken: true,
                          subtitle: difficultyName(card.difficulty),
                          action: 'Edit',
                          onTap: () => _edit(card),
                        ),
                      ),
                    if (state.cards.isEmpty && state.status == CustomCardStatus.failure)
                      EmptyStateWidget(
                        fill: false,
                        title: 'These cards could not be loaded.',
                        subtitle: state.errorMessage,
                        action: FilledButton(onPressed: _load, child: const Text('Try again')),
                      )
                    else if (state.cards.isEmpty)
                      EmptyStateWidget(
                        fill: false,
                        title: 'There are no cards in here yet.',
                        subtitle: 'Write a prompt, and notes to go with it if you like.',
                        action: FilledButton(onPressed: _edit, child: const Text('Add a card')),
                      ),
                  ],
                ),
          bottomNavigationBar: state.cards.isEmpty
              ? null
              : BottomActionBar(
                  child: FilledButton(
                    onPressed: () => context.push(AppRoutes.drawFrom(category: 'custom:${widget.category.categoryId}')),
                    child: const Text('Draw from this group'),
                  ),
                ),
        );
      },
    );
  }
}
