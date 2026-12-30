import 'dart:math' show Random;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/widgets/choice_field.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/prompt_text.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/card_draw/domain/entities/topic_card.dart';
import 'package:speakup/features/card_draw/presentation/models/card_detail_route_args.dart';
import 'package:speakup/features/card_draw/presentation/widgets/library_header.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:speakup/features/favorites/presentation/bloc/favorites_state.dart';

/// Library, Saved: the cards someone kept, by topic, with a way to be handed one of them.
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
    showUndoSnackBar(context, message: 'Taken out of Saved', onUndo: () => bloc.add(FavoriteRestored(card.cardId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<FavoritesBloc, FavoritesState>(
          listenWhen: (FavoritesState p, FavoritesState c) => c.errorMessage != null && c.errorMessage != p.errorMessage && c.cards.isNotEmpty,
          listener: (BuildContext context, FavoritesState state) => ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
          builder: (BuildContext context, FavoritesState state) {
            if (state.cards.isEmpty && state.status != FavoritesStatus.success && state.status != FavoritesStatus.failure) {
              return const LoadingWidget(message: 'Finding your saved cards…');
            }
            final List<String> topics = state.cards.map((TopicCard c) => c.category).toSet().toList()..sort();
            // The chosen topic goes away with its last card.
            final String? topic = topics.contains(_topic) ? _topic : null;
            final List<TopicCard> cards = topic == null ? state.cards : state.cards.where((TopicCard c) => c.category == topic).toList();
            return PageBody(
              centered: false,
              children: <Widget>[
                LibraryHeader(
                  current: AppRoutes.saved,
                  action: cards.length < 2
                      ? null
                      : TextButton(
                          style: AppTheme.accentText(context),
                          onPressed: () => _open(cards[Random().nextInt(cards.length)]),
                          child: const Text('Pick one for me'),
                        ),
                ),
                if (state.cards.isEmpty && state.status == FavoritesStatus.failure)
                  EmptyStateWidget(
                    fill: false,
                    title: 'Your saved cards could not be loaded.',
                    subtitle: state.errorMessage,
                    action: FilledButton(
                      onPressed: () => context.read<FavoritesBloc>().add(const FavoritesLoadRequested()),
                      child: const Text('Try again'),
                    ),
                  )
                else if (state.cards.isEmpty)
                  EmptyStateWidget(
                    fill: false,
                    title: 'Cards you save are kept here.',
                    subtitle: 'Press Save on any card to come back to it later.',
                    action: FilledButton(onPressed: () => context.push(AppRoutes.drawFrom()), child: const Text('Draw a card')),
                  ),
                if (topics.length > 1) _TopicField(topics: topics, selected: topic, onSelected: (String? t) => setState(() => _topic = t)),
                for (final TopicCard card in cards) _SavedRow(card: card, onOpen: () => _open(card), onRemove: () => _remove(card)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopicField extends StatelessWidget {
  const _TopicField({required this.topics, required this.selected, required this.onSelected});

  final List<String> topics;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: ChoiceField<String?>(
      label: 'Topic',
      options: <(String?, String)>[(null, 'Every topic'), for (final String t in topics) (t, t)],
      selected: selected,
      onSelected: onSelected,
    ),
  );
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.card, required this.onOpen, required this.onRemove});

  final TopicCard card;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return RuledRow(
      title: card.title,
      spoken: true,
      subtitle: cardMeta(card),
      onTap: onOpen,
      trailing: Flush.right(
        child: Tooltip(
          message: 'Take out of Saved',
          child: TextButton(onPressed: onRemove, child: const Text('Remove')),
        ),
      ),
    );
  }
}
