import 'package:flutter/material.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_spacing.dart';

/// Opens a sheet from the bottom edge. Its content should be an [AppSheet].
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(context: context, isScrollControlled: true, useSafeArea: true, builder: builder);
}

/// A sheet's title, the word that closes it, and a column that stays clear of the keyboard.
class AppSheet extends StatelessWidget {
  const AppSheet({required this.title, required this.children, super.key, this.controller});

  final String title;
  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 22))),
                  ),
                ),
                Flush.right(
                  child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}
