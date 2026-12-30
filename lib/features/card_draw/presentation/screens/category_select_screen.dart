import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/bottom_action_bar.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/features/card_draw/domain/entities/difficulty.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_bloc.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_event.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_state.dart';

/// Picks a topic and a difficulty to draw from.
class CategorySelectScreen extends StatelessWidget {
  const CategorySelectScreen({super.key, this.quickDraw = false});

  /// Opened from "Draw a card" rather than from a topic.
  final bool quickDraw;

  void _draw(BuildContext context, CategoryState state) {
    context.push(
      Uri(
        path: AppRoutes.cardDraw,
        queryParameters: <String, String>{'category': ?state.selectedCategoryKey, 'difficulty': ?state.difficultyFilter.asDifficulty?.raw},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoryBloc, CategoryState>(
      builder: (BuildContext context, CategoryState state) {
        final int count = state.selectedFilteredCount;
        return Scaffold(
          appBar: AppBar(title: Text(quickDraw ? 'Draw a card' : 'Choose a topic')),
          body: switch (state.status) {
            CategoryLoadStatus.success => _Topics(state: state),
            CategoryLoadStatus.failure => EmptyStateWidget(
              icon: Icons.error_outline,
              title: 'Could not load topics',
              subtitle: state.errorMessage,
              action: FilledButton(onPressed: () => context.read<CategoryBloc>().add(const CategoryLoadRequested()), child: const Text('Try again')),
            ),
            _ => const Center(child: CircularProgressIndicator.adaptive()),
          },
          bottomNavigationBar: state.status == CategoryLoadStatus.success
              ? BottomActionBar(
                  child: FilledButton(
                    onPressed: state.canDraw ? () => _draw(context, state) : null,
                    child: Text(count == 0 ? 'No cards here' : 'Draw from $count ${count == 1 ? 'card' : 'cards'}'),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _Topics extends StatelessWidget {
  const _Topics({required this.state});

  final CategoryState state;

  @override
  Widget build(BuildContext context) {
    final CategoryBloc bloc = context.read<CategoryBloc>();
    final EdgeInsets pad = AppLayout.pagePadding(context);
    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: pad.copyWith(bottom: AppSpacing.md),
          sliver: SliverToBoxAdapter(
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                for (final DifficultyFilter f in DifficultyFilter.values)
                  ChoiceChip(
                    label: Text(f == DifficultyFilter.all ? 'Any level' : f.label),
                    selected: state.difficultyFilter == f,
                    onSelected: (_) => bloc.add(DifficultyFilterChanged(f)),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: pad.copyWith(top: 0, bottom: AppSpacing.xxl),
          sliver: DecoratedSliver(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            sliver: SliverList.separated(
              itemCount: state.items.length + 1,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (BuildContext context, int i) {
                if (i == 0) {
                  return _TopicTile(
                    glyph: const CategoryGlyph(category: '', icon: Icons.style_outlined),
                    title: 'All topics',
                    count: state.allFilteredCount,
                    selected: state.selectedCategoryKey == null,
                    onTap: () => bloc.add(const CategoryFilterChanged(null)),
                  );
                }
                final CategoryListItem item = state.items[i - 1];
                return _TopicTile(
                  glyph: CategoryGlyph(category: item.displayName, emoji: item.emoji),
                  title: item.displayName,
                  count: item.filteredCount,
                  selected: state.selectedCategoryKey == item.key,
                  onTap: () => bloc.add(CategoryFilterChanged(item.key)),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.glyph, required this.title, required this.count, required this.selected, required this.onTap});

  final Widget glyph;
  final String title;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: onTap,
          leading: glyph,
          title: Text(title, style: selected ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700) : null),
          subtitle: Text('$count ${count == 1 ? 'card' : 'cards'}'),
          trailing: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: selected ? theme.colorScheme.primary : theme.colorScheme.outline,
          ),
        ),
      ),
    );
  }
}
