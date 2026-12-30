import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:speakup/config/router/app_routes.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/app_card.dart';
import 'package:speakup/core/widgets/category_glyph.dart';
import 'package:speakup/core/widgets/empty_state_widget.dart';
import 'package:speakup/core/widgets/swipe_to_delete.dart';
import 'package:speakup/core/widgets/undo_snack_bar.dart';
import 'package:speakup/features/custom_categories/domain/entities/custom_category.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_bloc.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_event.dart';
import 'package:speakup/features/custom_categories/presentation/bloc/custom_category_state.dart';
import 'package:speakup/features/custom_categories/presentation/widgets/category_editor_sheet.dart';

/// The user's own cards, in groups they name.
class MyCategoriesScreen extends StatelessWidget {
  const MyCategoriesScreen({super.key});

  Future<void> _open(BuildContext context, CustomCategory group) async {
    await context.push(AppRoutes.categoryDetail, extra: group);
    if (context.mounted) context.read<CustomCategoryBloc>().add(const CategoriesLoadRequested());
  }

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
        return Scaffold(
          appBar: AppBar(title: const Text('My cards')),
          floatingActionButton: state.categories.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => showCategoryEditorSheet(context: context),
                  icon: const Icon(Icons.add),
                  label: const Text('New group'),
                ),
          body: state.categories.isNotEmpty
              ? SingleChildScrollView(
                  // Room for the button to clear the last row.
                  padding: AppLayout.pagePadding(context).copyWith(bottom: AppSpacing.huge * 2),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: <Widget>[
                        for (final (int i, CustomCategory group) in state.categories.indexed) ...<Widget>[
                          if (i > 0) const Divider(),
                          _GroupRow(group: group, count: state.cardCounts[group.categoryId] ?? 0, onTap: () => _open(context, group)),
                        ],
                      ],
                    ),
                  ),
                )
              : switch (state.status) {
                  CustomCategoryStatus.success => EmptyStateWidget(
                    icon: Icons.edit_outlined,
                    title: 'Write your own cards',
                    subtitle: 'Make a group for an interview, a class or a talk, then add cards to it.',
                    action: FilledButton(
                      onPressed: () => showCategoryEditorSheet(context: context),
                      child: const Text('New group'),
                    ),
                  ),
                  CustomCategoryStatus.failure => EmptyStateWidget(
                    icon: Icons.error_outline,
                    title: 'Could not load your cards',
                    subtitle: state.errorMessage,
                    action: FilledButton(
                      onPressed: () => context.read<CustomCategoryBloc>().add(const CategoriesLoadRequested()),
                      child: const Text('Try again'),
                    ),
                  ),
                  _ => const Center(child: CircularProgressIndicator()),
                },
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
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.xs),
        leading: CategoryGlyph(category: group.name, emoji: group.iconEmoji),
        title: Text(group.name),
        subtitle: Text('$count ${count == 1 ? 'card' : 'cards'}'),
        trailing: MenuAnchor(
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
    );
  }
}
