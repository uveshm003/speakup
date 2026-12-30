import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/config/theme/app_text_styles.dart';
import 'package:speakup/core/widgets/choice_field.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/features/card_draw/domain/entities/difficulty.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_bloc.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_event.dart';
import 'package:speakup/features/card_draw/presentation/bloc/category_state.dart';
import 'package:speakup/features/card_draw/presentation/widgets/library_header.dart';

/// Library, Topics: tap one to draw a card from it, at the chosen level.
class TopicsScreen extends StatelessWidget {
  const TopicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<CategoryBloc, CategoryState>(
          builder: (BuildContext context, CategoryState state) {
            const Widget header = LibraryHeader(current: AppRoutes.topics);
            if (state.status == CategoryLoadStatus.failure) {
              return PageBody(
                centered: false,
                children: <Widget>[
                  header,
                  EmptyStateWidget(
                    fill: false,
                    title: 'The topics could not be loaded.',
                    subtitle: state.errorMessage,
                    action: FilledButton(
                      onPressed: () => context.read<CategoryBloc>().add(const CategoryLoadRequested()),
                      child: const Text('Try again'),
                    ),
                  ),
                ],
              );
            }
            if (state.status != CategoryLoadStatus.success) return const LoadingWidget(message: 'Opening the library…');

            void draw(String? key) => context.push(AppRoutes.drawFrom(category: key, difficulty: state.difficultyFilter.asDifficulty?.raw));
            return PageBody(
              centered: false,
              children: <Widget>[
                header,
                ChoiceField<DifficultyFilter>(
                  label: 'Level',
                  options: <(DifficultyFilter, String)>[for (final DifficultyFilter f in DifficultyFilter.values) (f, f.label)],
                  selected: state.difficultyFilter,
                  onSelected: (DifficultyFilter f) => context.read<CategoryBloc>().add(DifficultyFilterChanged(f)),
                ),
                const SizedBox(height: AppSpacing.sm),
                _TopicRow(name: 'Any topic', count: state.allFilteredCount, onTap: () => draw(null)),
                for (final CategoryListItem item in state.items)
                  _TopicRow(name: item.displayName, count: item.filteredCount, onTap: () => draw(item.key)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.name, required this.count, required this.onTap});

  final String name;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return RuledRow(
      title: name,
      spoken: true,
      titleColor: count == 0 ? theme.colorScheme.onSurfaceVariant : null,
      onTap: count == 0 ? null : onTap,
      trailing: Text(
        '$count',
        semanticsLabel: '$count ${count == 1 ? 'card' : 'cards'}',
        style: theme.textTheme.labelMedium?.copyWith(fontFeatures: AppTextStyles.figures),
      ),
    );
  }
}
