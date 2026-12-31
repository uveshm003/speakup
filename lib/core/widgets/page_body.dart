import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:speakup/core/widgets/flush.dart';
import 'package:speakup/config/theme/app_layout.dart';
import 'package:speakup/config/theme/app_spacing.dart';
import 'package:speakup/core/widgets/whole_words.dart';

/// A page's scrolling column, held to a width that is comfortable to read.
class PageBody extends StatelessWidget {
  const PageBody({required this.children, super.key, this.centered = true, this.top = AppSpacing.sm, this.bottom = AppSpacing.huge, this.maxWidth});

  final List<Widget> children;

  /// Pages beside the side list start at its edge; pages of their own sit in the middle.
  final bool centered;
  final double top;
  final double bottom;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final double gutter = AppLayout.gutter(context);
        // Clear of a camera cutout beside the page, where no SafeArea has seen to it already.
        final EdgeInsets cutout = MediaQuery.paddingOf(context);
        final double spare = math.max(0, c.maxWidth - cutout.horizontal - gutter * 2 - (maxWidth ?? AppLayout.readingWidth));
        return ListView(
          padding: EdgeInsets.fromLTRB(
            cutout.left + gutter + (centered ? spare / 2 : 0),
            top,
            cutout.right + gutter + (centered ? spare / 2 : spare),
            bottom,
          ),
          children: children,
        );
      },
    );
  }
}

/// The name of a tab, with at most one word to press on the right.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final Widget name = Semantics(header: true, child: WholeWords(title, style: Theme.of(context).textTheme.titleLarge));
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.touch),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) => AppLayout.isTight(context, c.maxWidth)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    name,
                    if (action != null) Flush.left(child: action!),
                  ],
                )
              : Row(
                  children: <Widget>[
                    Expanded(child: name),
                    // The word lines up with the edge of the column; only its press area runs past it.
                    if (action != null) Flush.right(child: action!),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The words at the top right of a page of its own. They stop growing before they would run off the screen, as the bar cannot.
class BarActions extends StatelessWidget {
  const BarActions({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}
