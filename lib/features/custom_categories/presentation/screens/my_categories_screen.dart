import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_theme.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/loading_widget.dart';
import 'package:speakup/core/widgets/page_body.dart';
import 'package:speakup/core/widgets/ruled_row.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/card_draw/presentation/widgets/library_header.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_event.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_state.dart';
import 'package:speakup/features/custom_categories/presentation/widgets/category_editor_sheet.dart';

/// Library, My cards: the user's own cards, in groups they name.
class MyCategoriesScreen extends StatelessWidget {
  const MyCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CustomCategoryBloc, CustomCategoryState>(
      listenWhen: (CustomCategoryState p, CustomCategoryState c) => c.pendingDeletion != null && c.pendingDeletion != p.pendingDeletion,
      listener: (BuildContext context, CustomCategoryState state) {
        final CustomCategoryBloc bloc = context.read<CustomCategoryBloc>();
        showUndoSnackBar(
          context,
          message: 'Deleted "${state.pendingDeletion!.name}"',
          onUndo: () {
            if (!bloc.isClosed) bloc.add(const CategoryDeleteUndoRequested());
          },
        );
      },
      builder: (BuildContext context, CustomCategoryState state) {
        if (state.categories.isEmpty && state.status != CustomCategoryStatus.success && state.status != CustomCategoryStatus.failure) {
          return const Scaffold(body: LoadingWidget(message: 'Finding your cards…'));
        }
        return Scaffold(
          body: SafeArea(
            child: PageBody(
              centered: false,
              children: <Widget>[
                LibraryHeader(
                  current: AppRoutes.myCards,
                  action: state.categories.isEmpty
                      ? null
                      : TextButton(
                          style: AppTheme.accentText(context),
                          onPressed: () => showCategoryEditorSheet(context: context),
                          child: const Text('New group'),
                        ),
                ),
                if (state.categories.isEmpty && state.status == CustomCategoryStatus.failure)
                  EmptyStateWidget(
                    fill: false,
                    title: 'Your cards could not be loaded.',
                    subtitle: state.errorMessage,
                    action: FilledButton(
                      onPressed: () => context.read<CustomCategoryBloc>().add(const CategoriesLoadRequested()),
                      child: const Text('Try again'),
                    ),
                  )
                else if (state.categories.isEmpty)
                  EmptyStateWidget(
                    fill: false,
                    title: 'Write the questions you expect to be asked.',
                    subtitle: 'Make a group for an interview, a class or a talk, then add cards to it.',
                    action: FilledButton(
                      onPressed: () => showCategoryEditorSheet(context: context),
                      child: const Text('New group'),
                    ),
                  ),
                for (final CustomCategory group in state.categories)
                  _GroupRow(
                    group: group,
                    count: state.cardCounts[group.categoryId] ?? 0,
                    onTap: () => context.push(AppRoutes.categoryDetail, extra: group),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.group, required this.count, required this.onTap});

  final CustomCategory group;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    void delete() => context.read<CustomCategoryBloc>().add(CategoryDeleteRequested(group.categoryId));
    return SwipeToDelete(
      id: group.categoryId,
      onDelete: delete,
      child: RuledRow(
        title: group.name,
        spoken: true,
        subtitle: '$count ${count == 1 ? 'card' : 'cards'}',
        onTap: onTap,
        trailing: Flush.right(
          child: MenuAnchor(
            menuChildren: <Widget>[
              MenuItemButton(
                onPressed: () => showCategoryEditorSheet(context: context, editing: group),
                child: const Text('Edit'),
              ),
              MenuItemButton(onPressed: delete, child: const Text('Delete')),
            ],
            builder: (BuildContext context, MenuController menu, _) => IconButton(
              tooltip: 'More for ${group.name}',
              icon: const Icon(Icons.more_vert),
              onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            ),
          ),
        ),
      ),
    );
  }
}
