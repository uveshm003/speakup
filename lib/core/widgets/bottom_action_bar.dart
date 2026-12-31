import 'package:flutter/material.dart';

import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';

/// Holds a page's main action at the bottom edge, clear of the system bar.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({required this.child, super.key, this.pageWidth});

  final Widget child;

  /// The width of the column above, when it is wider than usual. The action then starts at its left edge.
  final double? pageWidth;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppLayout.gutter(context), vertical: AppSpacing.md),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: pageWidth ?? AppLayout.readingWidth),
              child: Align(
                heightFactor: 1,
                alignment: Alignment.centerLeft,
                child: SizedBox(width: pageWidth == null ? double.infinity : 400, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A page's main action with a lesser one before it; one above the other when large text leaves too little room.
class ActionPair extends StatelessWidget {
  const ActionPair({required this.primary, required this.onPrimary, required this.secondary, required this.onSecondary, super.key});

  final String primary;
  final VoidCallback? onPrimary;
  final String secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final Widget main = FilledButton(
      onPressed: onPrimary,
      child: Text(primary, textAlign: TextAlign.center),
    );
    final Widget other = TextButton(
      onPressed: onSecondary,
      child: Text(secondary, textAlign: TextAlign.center),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => AppLayout.isTight(context, c.maxWidth)
          ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[main, other])
          : Row(
              children: <Widget>[
                other,
                const SizedBox(width: AppSpacing.md),
                Expanded(child: main),
              ],
            ),
    );
  }
}
