import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'package:speakup/config/theme/app_spacing.dart';

/// Lets a row be swiped away. Whoever holds the list must drop the row in [onDelete].
class SwipeToDelete extends StatelessWidget {
  const SwipeToDelete({required this.id, required this.onDelete, required this.child, super.key, this.confirm});

  final String id;
  final VoidCallback onDelete;

  /// Asked first, for what cannot be undone.
  final Future<bool> Function()? confirm;
  final Widget child;

  Future<void> _ask() async {
    if (confirm == null || await confirm!()) onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      // A swipe is out of reach for a screen reader, so the row offers it by name as well.
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{const CustomSemanticsAction(label: 'Delete'): _ask},
      child: Dismissible(
        key: ValueKey<String>(id),
        direction: DismissDirection.endToStart,
        confirmDismiss: confirm == null ? null : (_) => confirm!(),
        onDismissed: (_) => onDelete(),
        background: ColoredBox(
          color: theme.colorScheme.error,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xl),
              child: Text('Delete', style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onError)),
            ),
          ),
        ),
        child: ColoredBox(color: theme.colorScheme.surface, child: child),
      ),
    );
  }
}
