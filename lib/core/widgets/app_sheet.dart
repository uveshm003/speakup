import 'package:flutter/material.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/whole_words.dart';

/// Opens a sheet from the bottom edge. Its content should be an [AppSheet].
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) {
  // Over the tabs too: under them, another tab could be opened with a recording still playing in a sheet out of sight.
  return showModalBottomSheet<T>(context: context, useRootNavigator: true, isScrollControlled: true, useSafeArea: true, builder: builder);
}

/// Whether the page or sheet around [context] is still the one on top. After waiting for something to save, it may already be
/// on its way out, and closing it again would close the page under it.
bool stillOpen(BuildContext context) => ModalRoute.of(context)?.isCurrent ?? false;

/// The middle of [context]'s part of the screen, where an iPad's share sheet can point. It refuses to open without a place.
Rect centreOf(BuildContext context) {
  final RenderBox box = context.findRenderObject()! as RenderBox;
  return Rect.fromCenter(center: box.localToGlobal(box.size.center(Offset.zero)), width: 1, height: 1);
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
                    child: Semantics(header: true, child: WholeWords(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 22))),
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
