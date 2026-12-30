import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_spacing.dart';

/// Lets a row be swiped away. Whoever holds the list must drop the row in [onDelete].
class SwipeToDelete extends StatelessWidget {
  const SwipeToDelete({required this.id, required this.onDelete, required this.child, super.key});

  final String id;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey<String>(id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: ColoredBox(
        color: scheme.errorContainer,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xl),
            child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
          ),
        ),
      ),
      child: child,
    );
  }
}
